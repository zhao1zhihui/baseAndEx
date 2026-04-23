//
//  MapPermission.swift
//  baseAndEx
//
//  Created by wb-zhaozhihui on 2026/3/9.
//
//  基本用法：
//  MapChainBuilder.start()
//      .addCamera(key: "camera")
//      .addLocation(key: "location")
//      .addNotification(key: "notification")
//      .setStart(key: "camera")
//      .setGlobalCondition { result, context in
//          if !result.isAuthorized {
//              return .jump(to: "notification")  // 失败时跳转到通知权限
//          }
//          return .next
//      }
//      .execute { results in
//          // 处理结果
//      }
//
//  自定义执行顺序：
//  MapChainBuilder.start()
//      .addCamera(key: "camera")
//      .addLocation(key: "location")
//      .addNotification(key: "notification")
//      .setExecutionOrder(["location", "camera", "notification"])
//      .execute { results in }
//
//  失败时跳过：
//  MapChainBuilder.start()
//      .addCamera(key: "camera")
//      .addLocation(key: "location")
//      .setCondition(key: "camera") { result, context in
//          return result.isAuthorized ? .next : .skip
//      }
//      .execute { results in }
//
//  失败后重试：
//  MapChainBuilder.start()
//      .addCamera(key: "camera")
//      .setCondition(key: "camera") { result, context in
//          if !result.isAuthorized {
//              return .custom(.retry)
//          }
//          return .next
//      }
//      .execute { results in }
//

import UIKit
import AVFoundation
import CoreLocation
import UserNotifications

// MARK: - 权限结果枚举
enum MapPermissionResult {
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

// MARK: - 映射结构上下文
class MapChainContext {
    var previousResult: MapPermissionResult?
    var previousPermissionType: PermissionType?
    var customData: [String: Any] = [:]
    var shouldStop: Bool = false
    
    init() {}
}

// MARK: - 映射节点结果
struct MapChainNodeResult {
    let permissionType: PermissionType
    let result: MapPermissionResult
    let context: MapChainContext
}

// MARK: - 处理器决策
enum MapHandlerDecision {
    case next           // 继续执行下一个处理器
    case skip           // 跳过剩余处理器
    case stop           // 停止整个链
    case jump(to: String)  // 跳转到指定键的处理器
    case custom(HandlerDecisionType)
    
    enum HandlerDecisionType {
        case retry       // 重试当前权限
        case callback(() -> Void)      // 自定义回调
    }
}

// MARK: - 条件决策闭包类型
typealias MapConditionHandler = (MapPermissionResult, MapChainContext) -> MapHandlerDecision
typealias MapCompletionHandler = ([MapChainNodeResult]) -> Void

// MARK: - 映射节点协议
protocol MapChainNode: AnyObject {
    var permissionType: PermissionType { get }
    var conditionHandler: MapConditionHandler? { get set }
    
    func handle(context: MapChainContext, completion: @escaping (MapPermissionResult) -> Void)
}

// MARK: - 基础映射节点抽象类
class MapBaseNode: NSObject, MapChainNode {
    let permissionType: PermissionType
    var conditionHandler: MapConditionHandler?
    
    init(permissionType: PermissionType) {
        self.permissionType = permissionType
    }
    
    func handle(context: MapChainContext, completion: @escaping (MapPermissionResult) -> Void) {
        checkAndRequestPermission { [weak self] result in
            guard let self = self else { return }
            
            context.previousResult = result
            context.previousPermissionType = self.permissionType
            
            if let condition = self.conditionHandler {
                let decision = condition(result, context)
                self.processDecision(decision: decision, context: context, currentResult: result, completion: completion)
            } else {
                completion(result)
            }
        }
    }
    
    func checkAndRequestPermission(completion: @escaping (MapPermissionResult) -> Void) {
        fatalError("子类必须实现 checkAndRequestPermission 方法")
    }
    
    func processDecision(decision: MapHandlerDecision, context: MapChainContext, currentResult: MapPermissionResult, completion: @escaping (MapPermissionResult) -> Void) {
        // 决策处理在执行器中进行
        completion(currentResult)
    }
}

// MARK: - 相机权限节点
class MapCameraNode: MapBaseNode {
    private let config: PermissionRequestConfig
    
    init(config: PermissionRequestConfig = PermissionRequestConfig()) {
        self.config = config
        super.init(permissionType: .camera)
    }
    
    override func checkAndRequestPermission(completion: @escaping (MapPermissionResult) -> Void) {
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
    
    private func handleNotDetermined(completion: @escaping (MapPermissionResult) -> Void) {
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
    
    private func handleDeniedOrRestricted(isRestricted: Bool, completion: @escaping (MapPermissionResult) -> Void) {
        let failureType: MapPermissionResult.FailureType = isRestricted ? .restricted : .denied
        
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
    
    private func requestSystem(completion: @escaping (MapPermissionResult) -> Void) {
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

// MARK: - 位置权限节点
class MapLocationNode: MapBaseNode, CLLocationManagerDelegate {
    private let config: PermissionRequestConfig
    private let locationManager = CLLocationManager()
    private var requestCompletion: ((MapPermissionResult) -> Void)?
    private var permissionCompletion: ((MapPermissionResult) -> Void)?
    private var isRequestingLocation = false
    
    init(config: PermissionRequestConfig = PermissionRequestConfig()) {
        self.config = config
        super.init(permissionType: .location)
        self.locationManager.delegate = self
    }
    
    override func checkAndRequestPermission(completion: @escaping (MapPermissionResult) -> Void) {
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
    
    private func handleSystemRequestResult(_ result: MapPermissionResult) {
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

// MARK: - 通知权限节点
class MapNotificationNode: MapBaseNode {
    private let config: PermissionRequestConfig
    
    init(config: PermissionRequestConfig = PermissionRequestConfig()) {
        self.config = config
        super.init(permissionType: .notification)
    }
    
    override func checkAndRequestPermission(completion: @escaping (MapPermissionResult) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.handleStatus(status: settings.authorizationStatus, completion: completion)
            }
        }
    }
    
    private func handleStatus(status: UNAuthorizationStatus, completion: @escaping (MapPermissionResult) -> Void) {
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
    
    private func handleNotDetermined(completion: @escaping (MapPermissionResult) -> Void) {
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
    
    private func handleDenied(completion: @escaping (MapPermissionResult) -> Void) {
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
    
    private func requestSystem(completion: @escaping (MapPermissionResult) -> Void) {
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

// MARK: - 映射结构构建器
class MapChainBuilder {
    private var nodeMap: [String: MapChainNode] = [:]
    private var startKey: String?
    private var globalCondition: MapConditionHandler?
    private var executionOrder: [String] = []
    
    func addNode(_ key: String, node: MapChainNode) -> MapChainBuilder {
        nodeMap[key] = node
        if startKey == nil {
            startKey = key
        }
        executionOrder.append(key)
        return self
    }
    
    func addCamera(key: String, config: PermissionRequestConfig = PermissionRequestConfig()) -> MapChainBuilder {
        let node = MapCameraNode(config: config)
        addNode(key, node: node)
        return self
    }
    
    func addLocation(key: String, config: PermissionRequestConfig = PermissionRequestConfig()) -> MapChainBuilder {
        let node = MapLocationNode(config: config)
        addNode(key, node: node)
        return self
    }
    
    func addNotification(key: String, config: PermissionRequestConfig = PermissionRequestConfig()) -> MapChainBuilder {
        let node = MapNotificationNode(config: config)
        addNode(key, node: node)
        return self
    }
    
    func setStart(key: String) -> MapChainBuilder {
        if nodeMap.keys.contains(key) {
            startKey = key
        }
        return self
    }
    
    func setGlobalCondition(_ condition: @escaping MapConditionHandler) -> MapChainBuilder {
        self.globalCondition = condition
        applyConditionToAll()
        return self
    }
    
    func setCondition(key: String, _ condition: @escaping MapConditionHandler) -> MapChainBuilder {
        if let node = nodeMap[key] {
            node.conditionHandler = condition
        }
        return self
    }
    
    private func applyConditionToAll() {
        guard let condition = globalCondition else { return }
        for (_, node) in nodeMap {
            node.conditionHandler = condition
        }
    }
    
    func setExecutionOrder(_ keys: [String]) -> MapChainBuilder {
        var validKeys: [String] = []
        for key in keys {
            if nodeMap.keys.contains(key) {
                validKeys.append(key)
            }
        }
        if !validKeys.isEmpty {
            executionOrder = validKeys
            startKey = validKeys.first
        }
        return self
    }
    
    func build() -> (nodeMap: [String: MapChainNode], startKey: String?, executionOrder: [String]) {
        return (nodeMap, startKey, executionOrder)
    }
}

// MARK: - 映射结构执行器
class MapChainExecutor {
    private let nodeMap: [String: MapChainNode]
    private let startKey: String?
    private let executionOrder: [String]
    private var results: [MapChainNodeResult] = []
    
    init(nodeMap: [String: MapChainNode], startKey: String?, executionOrder: [String]) {
        self.nodeMap = nodeMap
        self.startKey = startKey
        self.executionOrder = executionOrder
    }
    
    func execute(completion: @escaping MapCompletionHandler) {
        guard let start = startKey, let startNode = nodeMap[start] else {
            completion([])
            return
        }
        
        results.removeAll()
        let context = MapChainContext()
        
        executeNode(startNode, key: start, context: context, completion: completion)
    }
    
    private func executeNode(_ node: MapChainNode, key: String, context: MapChainContext, completion: @escaping MapCompletionHandler) {
        node.handle(context: context) { [weak self] result in
            guard let self = self else { return }
            
            let nodeResult = MapChainNodeResult(
                permissionType: context.previousPermissionType ?? node.permissionType,
                result: result,
                context: context
            )
            self.results.append(nodeResult)
            
            if let condition = node.conditionHandler {
                let decision = condition(result, context)
                self.processDecision(decision: decision, context: context, completion: completion)
            } else {
                self.proceedToNext(currentKey: key, context: context, completion: completion)
            }
        }
    }
    
    private func processDecision(decision: MapHandlerDecision, context: MapChainContext, completion: @escaping MapCompletionHandler) {
        switch decision {
        case .next:
            if let lastResult = results.last, let currentKey = executionOrder.first(where: { 
                if let node = nodeMap[$0] {
                    return node.permissionType == lastResult.permissionType
                }
                return false
            }) {
                proceedToNext(currentKey: currentKey, context: context, completion: completion)
            } else {
                completion(results)
            }
            
        case .skip:
            completion(results)
            
        case .stop:
            context.shouldStop = true
            completion(results)
            
        case .jump(let targetKey):
            if let targetNode = nodeMap[targetKey] {
                executeNode(targetNode, key: targetKey, context: context, completion: completion)
            } else {
                completion(results)
            }
            
        case .custom(let type):
            switch type {
            case .retry:
                if let lastResult = results.last, let currentKey = executionOrder.first(where: { 
                    if let node = nodeMap[$0] {
                        return node.permissionType == lastResult.permissionType
                    }
                    return false
                }) {
                    if let currentNode = nodeMap[currentKey] {
                        executeNode(currentNode, key: currentKey, context: context, completion: completion)
                    } else {
                        completion(results)
                    }
                } else {
                    completion(results)
                }
                
            case .callback(let callback):
                callback()
                if let lastResult = results.last, let currentKey = executionOrder.first(where: { 
                    if let node = nodeMap[$0] {
                        return node.permissionType == lastResult.permissionType
                    }
                    return false
                }) {
                    proceedToNext(currentKey: currentKey, context: context, completion: completion)
                } else {
                    completion(results)
                }
            }
        }
    }
    
    private func proceedToNext(currentKey: String, context: MapChainContext, completion: @escaping MapCompletionHandler) {
        if context.shouldStop {
            completion(results)
            return
        }
        
        if let currentIndex = executionOrder.firstIndex(of: currentKey), currentIndex < executionOrder.count - 1 {
            let nextKey = executionOrder[currentIndex + 1]
            if let nextNode = nodeMap[nextKey] {
                executeNode(nextNode, key: nextKey, context: context, completion: completion)
            } else {
                completion(results)
            }
        } else {
            completion(results)
        }
    }
}

// MARK: - 便捷使用方法
extension MapChainBuilder {
    static func start() -> MapChainBuilder {
        return MapChainBuilder()
    }
    
    func execute(completion: @escaping MapCompletionHandler) {
        let (nodeMap, startKey, executionOrder) = build()
        let executor = MapChainExecutor(nodeMap: nodeMap, startKey: startKey, executionOrder: executionOrder)
        executor.execute(completion: completion)
    }
}
