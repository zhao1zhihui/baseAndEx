//
//  CHPermission.swift
//  baseAndEx
//
//  Created by wb-zhaozhihui on 2026/3/9.
//
//  基本用法：
//  CHChainBuilder.start()
//      .addCamera()
//      .addLocation()
//      .addNotification()
//      .execute { results in
//          // 处理所有结果
//      }
//
//  失败时跳过：
//  CHChainBuilder.start()
//      .addCamera()
//      .onFailureSkip()
//      .addLocation()
//      .execute { results in }
//
//  失败时停止：
//  CHChainBuilder.start()
//      .addCamera()
//      .onFailureStop()
//      .addLocation()
//      .execute { results in }
//
//  失败后跳转到指定权限：
//  CHChainBuilder.start()
//      .addCamera()
//      .onFailureJump(to: .notification)
//      .addLocation()
//      .addNotification()
//      .execute { results in }
//
//  自定义条件：
//  CHChainBuilder.start()
//      .addCamera()
//      .setGlobalCondition { result, context in
//          if result.isAuthorized {
//              return .next
//          } else {
//              return .skip
//          }
//      }
//      .addLocation()
//      .execute { results in }
//

import UIKit
import AVFoundation
import CoreLocation
import UserNotifications

// MARK: - 权限结果枚举
enum CHPermissionResult {
    case success(SuccessType)
    case failure(FailureType)
    case skipped
    case stopped
    
    enum SuccessType {
        case authorized
        case requested
    }
    
    enum FailureType: Error {
        case denied
        case requestDenied
        case restricted
        case systemError(Error?)
    }
    
    var isAuthorized: Bool {
        switch self {
        case .success: return true
        default: return false
        }
    }
}

// MARK: - 链式上下文
class CHChainContext {
    var previousResult: CHPermissionResult?
    var previousPermissionType: PermissionType?
    var customData: [String: Any] = [:]
    var shouldStop: Bool = false
    
    init() {}
}

// MARK: - 链式结果
struct CHChainNodeResult {
    let permissionType: PermissionType
    let result: CHPermissionResult
    let context: CHChainContext
}

// MARK: - 处理器决策
enum CHHandlerDecision {
    case next           // 继续执行下一个处理器
    case skip           // 跳过剩余处理器
    case stop           // 停止整个链
    case custom(HandlerDecisionType)
    
    enum HandlerDecisionType {
        case retry       // 重试当前权限
        case jump(to: PermissionType)  // 跳转到指定权限
        case callback(() -> Void)      // 自定义回调
    }
}

// MARK: - 条件决策闭包类型
typealias CHConditionHandler = (CHPermissionResult, CHChainContext) -> CHHandlerDecision
typealias CHCompletionHandler = ([CHChainNodeResult]) -> Void

// MARK: - 链式处理器协议
protocol CHChainHandler: AnyObject {
    var permissionType: PermissionType { get }
    var nextHandler: CHChainHandler? { get set }
    var conditionHandler: CHConditionHandler? { get set }
    
    func handle(context: CHChainContext, completion: @escaping (CHPermissionResult) -> Void)
}

// MARK: - 基础处理器抽象类
class CHBaseHandler:NSObject, CHChainHandler {
    let permissionType: PermissionType
    var nextHandler: CHChainHandler?
    var conditionHandler: CHConditionHandler?
    
    init(permissionType: PermissionType) {
        self.permissionType = permissionType
    }
    
    func handle(context: CHChainContext, completion: @escaping (CHPermissionResult) -> Void) {
        checkAndRequestPermission { [weak self] result in
            guard let self = self else { return }
            
            context.previousResult = result
            context.previousPermissionType = self.permissionType
            
            if let condition = self.conditionHandler {
                let decision = condition(result, context)
                self.processDecision(decision: decision, context: context, currentResult: result, completion: completion)
            } else {
                self.proceedToNext(result: result, context: context, completion: completion)
            }
        }
    }
    
    func checkAndRequestPermission(completion: @escaping (CHPermissionResult) -> Void) {
        fatalError("子类必须实现 checkAndRequestPermission 方法")
    }
    
    func processDecision(decision: CHHandlerDecision, context: CHChainContext, currentResult: CHPermissionResult, completion: @escaping (CHPermissionResult) -> Void) {
        switch decision {
        case .next:
            proceedToNext(result: currentResult, context: context, completion: completion)
            
        case .skip:
            skipRemaining(context: context, completion: completion)
            
        case .stop:
            context.shouldStop = true
            completion(currentResult)
            
        case .custom(let type):
            handleCustomDecision(type: type, context: context, currentResult: currentResult, completion: completion)
        }
    }
    
    func proceedToNext(result: CHPermissionResult, context: CHChainContext, completion: @escaping (CHPermissionResult) -> Void) {
        if let next = nextHandler, !context.shouldStop {
            next.handle(context: context) { nextResult in
                completion(nextResult)
            }
        } else {
            completion(result)
        }
    }
    
    func skipRemaining(context: CHChainContext, completion: @escaping (CHPermissionResult) -> Void) {
        if let next = nextHandler {
            var skipContext = context
            skipContext.shouldStop = true
            skipToEnd(from: next, context: skipContext) {
                completion(.skipped)
            }
        } else {
            completion(.skipped)
        }
    }
    
    private func skipToEnd(from handler: CHChainHandler, context: CHChainContext, completion: @escaping () -> Void) {
        if let next = handler.nextHandler {
            skipToEnd(from: next, context: context, completion: completion)
        } else {
            completion()
        }
    }
    
    func handleCustomDecision(type: CHHandlerDecision.HandlerDecisionType, context: CHChainContext, currentResult: CHPermissionResult, completion: @escaping (CHPermissionResult) -> Void) {
        switch type {
        case .retry:
            checkAndRequestPermission { [weak self] result in
                guard let self = self else { return }
                context.previousResult = result
                
                if let condition = self.conditionHandler {
                    let decision = condition(result, context)
                    self.processDecision(decision: decision, context: context, currentResult: result, completion: completion)
                } else {
                    self.proceedToNext(result: result, context: context, completion: completion)
                }
            }
            
        case .jump(let targetType):
            findAndExecuteHandler(type: targetType, context: context, completion: completion)
            
        case .callback(let callback):
            callback()
            proceedToNext(result: currentResult, context: context, completion: completion)
        }
    }
    
    private func findAndExecuteHandler(type: PermissionType, context: CHChainContext, completion: @escaping (CHPermissionResult) -> Void) {
        var current: CHChainHandler? = self
        while let handler = current {
            if handler.permissionType == type {
                handler.handle(context: context, completion: completion)
                return
            }
            current = handler.nextHandler
        }
        completion(.stopped)
    }
}

// MARK: - 相机权限处理器
class CHCameraHandler: CHBaseHandler {
    private let config: PermissionRequestConfig
    
    init(config: PermissionRequestConfig = PermissionRequestConfig()) {
        self.config = config
        super.init(permissionType: .camera)
    }
    
    override func checkAndRequestPermission(completion: @escaping (CHPermissionResult) -> Void) {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        
        switch status {
        case .authorized:
            DispatchQueue.main.async {
                completion(.success(.authorized))
            }
            
        case .notDetermined:
            handleNotDetermined(completion: completion)
            
        case .denied, .restricted:
            handleDeniedOrRestricted(isRestricted: status == .restricted, completion: completion)
            
        @unknown default:
            completion(.failure(.systemError(nil)))
        }
    }
    
    private func handleNotDetermined(completion: @escaping (CHPermissionResult) -> Void) {
        switch config.preRequestStrategy {
        case .none:
            requestSystem(completion: completion)
            
        case .system:
            showSystemPreRequestAlert { [weak self] shouldContinue in
                guard let self = self else { return }
                if shouldContinue {
                    self.requestSystem(completion: completion)
                } else {
                    completion(.failure(.requestDenied))
                }
            }
            
        case .custom(let handler):
            handler(PermissionType.camera) { [weak self] shouldContinue in
                guard let self = self else { return }
                if shouldContinue {
                    self.requestSystem(completion: completion)
                } else {
                    completion(.failure(.requestDenied))
                }
            }
        }
    }
    
    private func handleDeniedOrRestricted(isRestricted: Bool, completion: @escaping (CHPermissionResult) -> Void) {
        let failureType: CHPermissionResult.FailureType = isRestricted ? .restricted : .denied
        
        switch config.postDeniedStrategy {
        case .none:
            completion(.failure(failureType))
            
        case .system:
            if isRestricted {
                showSystemRestrictedAlert {
                    completion(.failure(failureType))
                }
            } else {
                showSystemSettingsAlert {
                    completion(.failure(failureType))
                }
            }
            
        case .custom(let handler):
            handler(PermissionType.camera) {
                completion(.failure(failureType))
            }
        }
    }
    
    private func requestSystem(completion: @escaping (CHPermissionResult) -> Void) {
        AVCaptureDevice.requestAccess(for: .video) { granted in
            DispatchQueue.main.async {
                if granted {
                    completion(.success(.requested))
                } else {
                    completion(.failure(.requestDenied))
                }
            }
        }
    }
    
    private func showSystemPreRequestAlert(completion: @escaping (Bool) -> Void) {
        DispatchQueue.main.async {
            guard let topVC = UIApplication.shared.topViewController() else {
                completion(false)
                return
            }
            
            let alert = UIAlertController(
                title: "需要相机权限",
                message: "我们需要相机权限来拍照和录制视频，是否允许？",
                preferredStyle: .alert
            )
            
            alert.addAction(UIAlertAction(title: "不允许", style: .cancel) { _ in
                completion(false)
            })
            
            alert.addAction(UIAlertAction(title: "允许", style: .default) { _ in
                completion(true)
            })
            
            topVC.present(alert, animated: true)
        }
    }
    
    private func showSystemSettingsAlert(completion: @escaping () -> Void) {
        DispatchQueue.main.async {
            guard let topVC = UIApplication.shared.topViewController() else {
                completion()
                return
            }
            
            let alert = UIAlertController(
                title: "需要相机权限",
                message: "您已拒绝相机权限，需要前往设置开启才能使用拍照功能",
                preferredStyle: .alert
            )
            
            alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in
                completion()
            })
            
            alert.addAction(UIAlertAction(title: "去设置", style: .default) { _ in
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
                completion()
            })
            
            topVC.present(alert, animated: true)
        }
    }
    
    private func showSystemRestrictedAlert(completion: @escaping () -> Void) {
        DispatchQueue.main.async {
            guard let topVC = UIApplication.shared.topViewController() else {
                completion()
                return
            }
            
            let alert = UIAlertController(
                title: "相机权限受限",
                message: "您的相机权限受到限制，无法使用相关功能。",
                preferredStyle: .alert
            )
            
            alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in
                completion()
            })
            
            topVC.present(alert, animated: true)
        }
    }
}

// MARK: - 位置权限处理器
class CHLocationHandler: CHBaseHandler, CLLocationManagerDelegate {
    private let config: PermissionRequestConfig
    private let locationManager = CLLocationManager()
    private var requestCompletion: ((CHPermissionResult) -> Void)?
    private var permissionCompletion: ((CHPermissionResult) -> Void)?
    private var isRequestingLocation = false
    
    init(config: PermissionRequestConfig = PermissionRequestConfig()) {
        self.config = config
        super.init(permissionType: .location)
        self.locationManager.delegate = self
    }
    
    override func checkAndRequestPermission(completion: @escaping (CHPermissionResult) -> Void) {
        self.permissionCompletion = completion
        let status = locationManager.authorizationStatus
        handleStatus(status: status)
    }
    
    private func handleStatus(status: CLAuthorizationStatus) {
        switch status {
        case .authorizedAlways, .authorizedWhenInUse:
            handleAuthorized()
            
        case .notDetermined:
            handleNotDetermined()
            
        case .denied:
            handleDenied()
            
        case .restricted:
            handleRestricted()
            
        @unknown default:
            permissionCompletion?(.failure(.systemError(nil)))
            permissionCompletion = nil
        }
    }
    
    private func handleAuthorized() {
        if config.locationConfig.shouldRequestLocation {
            if let handler = config.locationConfig.handler {
                handler { [weak self] _ in
                    self?.permissionCompletion?(.success(.authorized))
                    self?.permissionCompletion = nil
                }
            } else {
                isRequestingLocation = true
                locationManager.desiredAccuracy = kCLLocationAccuracyBest
                locationManager.startUpdatingLocation()
                
                if !config.locationConfig.waitForCompletion {
                    permissionCompletion?(.success(.authorized))
                    permissionCompletion = nil
                }
            }
        } else {
            permissionCompletion?(.success(.authorized))
            permissionCompletion = nil
        }
    }
    
    private func handleNotDetermined() {
        switch config.preRequestStrategy {
        case .none:
            requestSystem()
            
        case .system:
            showSystemPreRequestAlert { [weak self] shouldContinue in
                guard let self = self else { return }
                if shouldContinue {
                    self.requestSystem()
                } else {
                    self.permissionCompletion?(.failure(.requestDenied))
                    self.permissionCompletion = nil
                }
            }
            
        case .custom(let handler):
            handler(PermissionType.location) { [weak self] shouldContinue in
                guard let self = self else { return }
                if shouldContinue {
                    self.requestSystem()
                } else {
                    self.permissionCompletion?(.failure(.requestDenied))
                    self.permissionCompletion = nil
                }
            }
        }
    }
    
    private func handleDenied() {
        switch config.postDeniedStrategy {
        case .none:
            permissionCompletion?(.failure(.denied))
            permissionCompletion = nil
            
        case .system:
            showSystemSettingsAlert { [weak self] in
                self?.permissionCompletion?(.failure(.denied))
                self?.permissionCompletion = nil
            }
            
        case .custom(let handler):
            handler(PermissionType.location) { [weak self] in
                self?.permissionCompletion?(.failure(.denied))
                self?.permissionCompletion = nil
            }
        }
    }
    
    private func handleRestricted() {
        switch config.postDeniedStrategy {
        case .none:
            permissionCompletion?(.failure(.restricted))
            permissionCompletion = nil
            
        case .system:
            showSystemRestrictedAlert { [weak self] in
                self?.permissionCompletion?(.failure(.restricted))
                self?.permissionCompletion = nil
            }
            
        case .custom(let handler):
            handler(PermissionType.location) { [weak self] in
                self?.permissionCompletion?(.failure(.restricted))
                self?.permissionCompletion = nil
            }
        }
    }
    
    private func requestSystem() {
        requestCompletion = { [weak self] result in
            self?.handleSystemRequestResult(result)
        }
        locationManager.requestWhenInUseAuthorization()
    }
    
    private func handleSystemRequestResult(_ result: CHPermissionResult) {
        switch result {
        case .success(let type):
            if config.locationConfig.shouldRequestLocation {
                if let handler = config.locationConfig.handler {
                    handler { [weak self] _ in
                        self?.permissionCompletion?(.success(type == .authorized ? .authorized : .requested))
                        self?.permissionCompletion = nil
                    }
                } else {
                    isRequestingLocation = true
                    locationManager.desiredAccuracy = kCLLocationAccuracyBest
                    locationManager.startUpdatingLocation()
                    
                    if !config.locationConfig.waitForCompletion {
                        permissionCompletion?(.success(type == .authorized ? .authorized : .requested))
                        permissionCompletion = nil
                    }
                }
            } else {
                permissionCompletion?(.success(type == .authorized ? .authorized : .requested))
                permissionCompletion = nil
            }
            
        case .failure(let error):
            permissionCompletion?(.failure(error))
            permissionCompletion = nil
            
        default:
            permissionCompletion?(result)
            permissionCompletion = nil
        }
    }
    
    private func showSystemPreRequestAlert(completion: @escaping (Bool) -> Void) {
        DispatchQueue.main.async {
            guard let topVC = UIApplication.shared.topViewController() else {
                completion(false)
                return
            }
            
            let alert = UIAlertController(
                title: "需要位置权限",
                message: "我们需要位置权限来获取您的位置信息，是否允许？",
                preferredStyle: .alert
            )
            
            alert.addAction(UIAlertAction(title: "不允许", style: .cancel) { _ in
                completion(false)
            })
            
            alert.addAction(UIAlertAction(title: "允许", style: .default) { _ in
                completion(true)
            })
            
            topVC.present(alert, animated: true)
        }
    }
    
    private func showSystemSettingsAlert(completion: @escaping () -> Void) {
        DispatchQueue.main.async {
            guard let topVC = UIApplication.shared.topViewController() else {
                completion()
                return
            }
            
            let alert = UIAlertController(
                title: "需要位置权限",
                message: "您已拒绝位置权限，需要前往设置开启才能使用定位功能",
                preferredStyle: .alert
            )
            
            alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in
                completion()
            })
            
            alert.addAction(UIAlertAction(title: "去设置", style: .default) { _ in
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
                completion()
            })
            
            topVC.present(alert, animated: true)
        }
    }
    
    private func showSystemRestrictedAlert(completion: @escaping () -> Void) {
        DispatchQueue.main.async {
            guard let topVC = UIApplication.shared.topViewController() else {
                completion()
                return
            }
            
            let alert = UIAlertController(
                title: "位置权限受限",
                message: "您的位置权限受到限制，无法使用相关功能。",
                preferredStyle: .alert
            )
            
            alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in
                completion()
            })
            
            topVC.present(alert, animated: true)
        }
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        
        if let requestCompletion = requestCompletion {
            DispatchQueue.main.async { [weak self] in
                switch status {
                case .authorizedAlways, .authorizedWhenInUse:
                    requestCompletion(.success(.requested))
                case .denied:
                    requestCompletion(.failure(.requestDenied))
                case .restricted:
                    requestCompletion(.failure(.restricted))
                default:
                    break
                }
                self?.requestCompletion = nil
            }
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard isRequestingLocation else { return }
        
        isRequestingLocation = false
        manager.stopUpdatingLocation()
        
        DispatchQueue.main.async { [weak self] in
            self?.permissionCompletion?(.success(.authorized))
            self?.permissionCompletion = nil
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard isRequestingLocation else { return }
        
        isRequestingLocation = false
        manager.stopUpdatingLocation()
        
        DispatchQueue.main.async { [weak self] in
            self?.permissionCompletion?(.success(.authorized))
            self?.permissionCompletion = nil
        }
    }
}

// MARK: - 通知权限处理器
class CHNotificationHandler: CHBaseHandler {
    private let config: PermissionRequestConfig
    
    init(config: PermissionRequestConfig = PermissionRequestConfig()) {
        self.config = config
        super.init(permissionType: .notification)
    }
    
    override func checkAndRequestPermission(completion: @escaping (CHPermissionResult) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.handleStatus(status: settings.authorizationStatus, completion: completion)
            }
        }
    }
    
    private func handleStatus(status: UNAuthorizationStatus, completion: @escaping (CHPermissionResult) -> Void) {
        switch status {
        case .authorized, .provisional, .ephemeral:
            completion(.success(.authorized))
            
        case .notDetermined:
            handleNotDetermined(completion: completion)
            
        case .denied:
            handleDenied(completion: completion)
            
        @unknown default:
            completion(.failure(.systemError(nil)))
        }
    }
    
    private func handleNotDetermined(completion: @escaping (CHPermissionResult) -> Void) {
        switch config.preRequestStrategy {
        case .none:
            requestSystem(completion: completion)
            
        case .system:
            showSystemPreRequestAlert { [weak self] shouldContinue in
                guard let self = self else { return }
                if shouldContinue {
                    self.requestSystem(completion: completion)
                } else {
                    completion(.failure(.requestDenied))
                }
            }
            
        case .custom(let handler):
            handler(PermissionType.notification) { [weak self] shouldContinue in
                guard let self = self else { return }
                if shouldContinue {
                    self.requestSystem(completion: completion)
                } else {
                    completion(.failure(.requestDenied))
                }
            }
        }
    }
    
    private func handleDenied(completion: @escaping (CHPermissionResult) -> Void) {
        switch config.postDeniedStrategy {
        case .none:
            completion(.failure(.denied))
            
        case .system:
            showSystemSettingsAlert {
                completion(.failure(.denied))
            }
            
        case .custom(let handler):
            handler(PermissionType.notification) {
                completion(.failure(.denied))
            }
        }
    }
    
    private func requestSystem(completion: @escaping (CHPermissionResult) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            DispatchQueue.main.async {
                if let error = error {
                    completion(.failure(.systemError(error)))
                } else if granted {
                    completion(.success(.requested))
                } else {
                    completion(.failure(.requestDenied))
                }
            }
        }
    }
    
    private func showSystemPreRequestAlert(completion: @escaping (Bool) -> Void) {
        DispatchQueue.main.async {
            guard let topVC = UIApplication.shared.topViewController() else {
                completion(false)
                return
            }
            
            let alert = UIAlertController(
                title: "需要通知权限",
                message: "我们需要通知权限来发送重要通知，是否允许？",
                preferredStyle: .alert
            )
            
            alert.addAction(UIAlertAction(title: "不允许", style: .cancel) { _ in
                completion(false)
            })
            
            alert.addAction(UIAlertAction(title: "允许", style: .default) { _ in
                completion(true)
            })
            
            topVC.present(alert, animated: true)
        }
    }
    
    private func showSystemSettingsAlert(completion: @escaping () -> Void) {
        DispatchQueue.main.async {
            guard let topVC = UIApplication.shared.topViewController() else {
                completion()
                return
            }
            
            let alert = UIAlertController(
                title: "需要通知权限",
                message: "您已拒绝通知权限，需要前往设置开启才能使用通知功能",
                preferredStyle: .alert
            )
            
            alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in
                completion()
            })
            
            alert.addAction(UIAlertAction(title: "去设置", style: .default) { _ in
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
                completion()
            })
            
            topVC.present(alert, animated: true)
        }
    }
}

// MARK: - 链式构建器
class CHChainBuilder {
    private var handlers: [CHChainHandler] = []
    private var globalCondition: CHConditionHandler?
    
    func addHandler(_ handler: CHChainHandler) -> CHChainBuilder {
        handlers.append(handler)
        return self
    }
    
    func addCamera(config: PermissionRequestConfig = PermissionRequestConfig()) -> CHChainBuilder {
        handlers.append(CHCameraHandler(config: config))
        return self
    }
    
    func addLocation(config: PermissionRequestConfig = PermissionRequestConfig()) -> CHChainBuilder {
        handlers.append(CHLocationHandler(config: config))
        return self
    }
    
    func addNotification(config: PermissionRequestConfig = PermissionRequestConfig()) -> CHChainBuilder {
        handlers.append(CHNotificationHandler(config: config))
        return self
    }
    
    func setGlobalCondition(_ condition: @escaping CHConditionHandler) -> CHChainBuilder {
        self.globalCondition = condition
        return self
    }
    
    func whenSuccess(_ handler: @escaping (CHPermissionResult, CHChainContext) -> Void) -> CHChainBuilder {
        let condition: CHConditionHandler = { result, context in
            if result.isAuthorized {
                handler(result, context)
            }
            return .next
        }
        applyConditionToAll(condition)
        return self
    }
    
    func whenFailure(_ handler: @escaping (CHPermissionResult, CHChainContext) -> Void) -> CHChainBuilder {
        let condition: CHConditionHandler = { result, context in
            if !result.isAuthorized {
                handler(result, context)
            }
            return .next
        }
        applyConditionToAll(condition)
        return self
    }
    
    func onSuccessStop() -> CHChainBuilder {
        let condition: CHConditionHandler = { result, _ in
            return result.isAuthorized ? .next : .next
        }
        applyConditionToAll(condition)
        return self
    }
    
    func onFailureStop() -> CHChainBuilder {
        let condition: CHConditionHandler = { result, context in
            if !result.isAuthorized {
                context.shouldStop = true
            }
            return result.isAuthorized ? .next : .stop
        }
        applyConditionToAll(condition)
        return self
    }
    
    func onFailureSkip() -> CHChainBuilder {
        let condition: CHConditionHandler = { result, _ in
            return result.isAuthorized ? .next : .skip
        }
        applyConditionToAll(condition)
        return self
    }
    
    func onFailureJump(to permissionType: PermissionType) -> CHChainBuilder {
        let condition: CHConditionHandler = { result, context in
            if !result.isAuthorized {
                return .custom(.jump(to: permissionType))
            }
            return .next
        }
        applyConditionToAll(condition)
        return self
    }
    
    func onFailureRetry() -> CHChainBuilder {
        let condition: CHConditionHandler = { result, _ in
            if !result.isAuthorized {
                return .custom(.retry)
            }
            return .next
        }
        applyConditionToAll(condition)
        return self
    }
    
    private func applyConditionToAll(_ condition: @escaping CHConditionHandler) {
        for handler in handlers {
            handler.conditionHandler = condition
        }
        globalCondition = condition
    }
    
    func build() -> CHChainHandler? {
        guard !handlers.isEmpty else { return nil }
        
        for (index, handler) in handlers.enumerated() {
            if index < handlers.count - 1 {
                handler.nextHandler = handlers[index + 1]
            }
        }
        
        return handlers.first
    }
}

// MARK: - 链式执行器
class CHChainExecutor {
    private let headHandler: CHChainHandler?
    private var results: [CHChainNodeResult] = []
    
    init(handler: CHChainHandler?) {
        self.headHandler = handler
    }
    
    func execute(completion: @escaping CHCompletionHandler) {
        guard let handler = headHandler else {
            completion([])
            return
        }
        
        results.removeAll()
        let context = CHChainContext()
        
        handler.handle(context: context) { [weak self] finalResult in
            self?.collectResults(result: CHChainNodeResult(
                permissionType: context.previousPermissionType ?? .camera,
                result: finalResult,
                context: context
            ), context: context, handler: handler)
            
            DispatchQueue.main.async {
                completion(self?.results ?? [])
            }
        }
    }
    
    private func collectResults(result: CHChainNodeResult, context: CHChainContext, handler: CHChainHandler) {
        results.append(result)
        
        if let next = handler.nextHandler, !context.shouldStop {
            next.handle(context: context) { [weak self] nextResult in
                self?.collectResults(
                    result: CHChainNodeResult(
                        permissionType: context.previousPermissionType ?? next.permissionType,
                        result: nextResult,
                        context: context
                    ),
                    context: context,
                    handler: next
                )
            }
        }
    }
}

// MARK: - 便捷使用方法
extension CHChainBuilder {
    static func start() -> CHChainBuilder {
        return CHChainBuilder()
    }
    
    func execute(completion: @escaping CHCompletionHandler) {
        let handler = build()
        let executor = CHChainExecutor(handler: handler)
        executor.execute(completion: completion)
    }
}
