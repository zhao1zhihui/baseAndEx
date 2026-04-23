//
//  TreePermission.swift
//  baseAndEx
//
//  Created by wb-zhaozhihui on 2026/3/9.
//
//  基本用法：
//  TreeChainBuilder.start()
//      .setRoot(TreeCameraNode())
//      .addBranch(TreeLocationNode())
//      .addBranch(TreeNotificationNode())
//      .setGlobalCondition { result, context in
//          // 成功走第一个分支，失败走第二个分支
//          return result.isAuthorized ? .branch(0) : .branch(1)
//      }
//      .execute { results in
//          // 处理结果
//      }
//
//  线性执行（使用默认分支）：
//  TreeChainBuilder.start()
//      .setRoot(TreeCameraNode())
//      .addNode(TreeLocationNode())
//      .addNode(TreeNotificationNode())
//      .execute { results in }
//
//  失败时跳过：
//  TreeChainBuilder.start()
//      .setRoot(TreeCameraNode())
//      .setCondition { result, context in
//          return result.isAuthorized ? .next : .skip
//      }
//      .addNode(TreeLocationNode())
//      .execute { results in }
//
//  失败后跳转到指定权限：
//  TreeChainBuilder.start()
//      .setRoot(TreeCameraNode())
//      .setCondition { result, context in
//          if !result.isAuthorized {
//              return .custom(.jump(to: .notification))
//          }
//          return .next
//      }
//      .addNode(TreeLocationNode())
//      .addNode(TreeNotificationNode())
//      .execute { results in }
//

import UIKit
import AVFoundation
import CoreLocation
import UserNotifications

// MARK: - 权限结果枚举
enum TreePermissionResult {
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

// MARK: - 树结构上下文
class TreeChainContext {
    var previousResult: TreePermissionResult?
    var previousPermissionType: PermissionType?
    var customData: [String: Any] = [:]
    var shouldStop: Bool = false
    
    init() {}
}

// MARK: - 树节点结果
struct TreeChainNodeResult {
    let permissionType: PermissionType
    let result: TreePermissionResult
    let context: TreeChainContext
}

// MARK: - 处理器决策
enum TreeHandlerDecision {
    case next           // 继续执行下一个处理器
    case skip           // 跳过剩余处理器
    case stop           // 停止整个链
    case branch(Int)    // 选择指定分支
    case custom(HandlerDecisionType)
    
    enum HandlerDecisionType {
        case retry       // 重试当前权限
        case jump(to: PermissionType)  // 跳转到指定权限
        case callback(() -> Void)      // 自定义回调
    }
}

// MARK: - 条件决策闭包类型
typealias TreeConditionHandler = (TreePermissionResult, TreeChainContext) -> TreeHandlerDecision
typealias TreeCompletionHandler = ([TreeChainNodeResult]) -> Void

// MARK: - 树节点协议
protocol TreeChainNode: AnyObject {
    var permissionType: PermissionType { get }
    var branches: [TreeChainNode] { get set }
    var conditionHandler: TreeConditionHandler? { get set }
    
    func handle(context: TreeChainContext, completion: @escaping (TreePermissionResult) -> Void)
}

// MARK: - 基础树节点抽象类
class TreeBaseNode: NSObject, TreeChainNode {
    let permissionType: PermissionType
    var branches: [TreeChainNode] = []
    var conditionHandler: TreeConditionHandler?
    
    init(permissionType: PermissionType) {
        self.permissionType = permissionType
    }
    
    func handle(context: TreeChainContext, completion: @escaping (TreePermissionResult) -> Void) {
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
    
    func checkAndRequestPermission(completion: @escaping (TreePermissionResult) -> Void) {
        fatalError("子类必须实现 checkAndRequestPermission 方法")
    }
    
    func processDecision(decision: TreeHandlerDecision, context: TreeChainContext, currentResult: TreePermissionResult, completion: @escaping (TreePermissionResult) -> Void) {
        switch decision {
        case .next:
            proceedToNext(result: currentResult, context: context, completion: completion)
            
        case .skip:
            skipRemaining(context: context, completion: completion)
            
        case .stop:
            context.shouldStop = true
            completion(currentResult)
            
        case .branch(let index):
            selectBranch(index: index, context: context, currentResult: currentResult, completion: completion)
            
        case .custom(let type):
            handleCustomDecision(type: type, context: context, currentResult: currentResult, completion: completion)
        }
    }
    
    func proceedToNext(result: TreePermissionResult, context: TreeChainContext, completion: @escaping (TreePermissionResult) -> Void) {
        if !branches.isEmpty && !context.shouldStop {
            let nextNode = branches[0]  // 默认选择第一个分支
            nextNode.handle(context: context) { nextResult in
                completion(nextResult)
            }
        } else {
            completion(result)
        }
    }
    
    func selectBranch(index: Int, context: TreeChainContext, currentResult: TreePermissionResult, completion: @escaping (TreePermissionResult) -> Void) {
        if index >= 0 && index < branches.count && !context.shouldStop {
            let selectedNode = branches[index]
            selectedNode.handle(context: context) { branchResult in
                completion(branchResult)
            }
        } else {
            completion(currentResult)
        }
    }
    
    func skipRemaining(context: TreeChainContext, completion: @escaping (TreePermissionResult) -> Void) {
        context.shouldStop = true
        completion(.skipped)
    }
    
    func handleCustomDecision(type: TreeHandlerDecision.HandlerDecisionType, context: TreeChainContext, currentResult: TreePermissionResult, completion: @escaping (TreePermissionResult) -> Void) {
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
            findAndExecuteNode(type: targetType, context: context, completion: completion)
            
        case .callback(let callback):
            callback()
            proceedToNext(result: currentResult, context: context, completion: completion)
        }
    }
    
    private func findAndExecuteNode(type: PermissionType, context: TreeChainContext, completion: @escaping (TreePermissionResult) -> Void) {
        if permissionType == type {
            handle(context: context, completion: completion)
            return
        }
        
        for branch in branches {
            if let treeNode = branch as? TreeBaseNode {
                treeNode.findAndExecuteNode(type: type, context: context, completion: completion)
                return
            }
        }
        
        completion(.stopped)
    }
}

// MARK: - 相机权限节点
class TreeCameraNode: TreeBaseNode {
    private let config: PermissionRequestConfig
    
    init(config: PermissionRequestConfig = PermissionRequestConfig()) {
        self.config = config
        super.init(permissionType: .camera)
    }
    
    override func checkAndRequestPermission(completion: @escaping (TreePermissionResult) -> Void) {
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
    
    private func handleNotDetermined(completion: @escaping (TreePermissionResult) -> Void) {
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
    
    private func handleDeniedOrRestricted(isRestricted: Bool, completion: @escaping (TreePermissionResult) -> Void) {
        let failureType: TreePermissionResult.FailureType = isRestricted ? .restricted : .denied
        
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
    
    private func requestSystem(completion: @escaping (TreePermissionResult) -> Void) {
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
class TreeLocationNode: TreeBaseNode, CLLocationManagerDelegate {
    private let config: PermissionRequestConfig
    private let locationManager = CLLocationManager()
    private var requestCompletion: ((TreePermissionResult) -> Void)?
    private var permissionCompletion: ((TreePermissionResult) -> Void)?
    private var isRequestingLocation = false
    
    init(config: PermissionRequestConfig = PermissionRequestConfig()) {
        self.config = config
        super.init(permissionType: .location)
        self.locationManager.delegate = self
    }
    
    override func checkAndRequestPermission(completion: @escaping (TreePermissionResult) -> Void) {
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
    
    private func handleSystemRequestResult(_ result: TreePermissionResult) {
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
class TreeNotificationNode: TreeBaseNode {
    private let config: PermissionRequestConfig
    
    init(config: PermissionRequestConfig = PermissionRequestConfig()) {
        self.config = config
        super.init(permissionType: .notification)
    }
    
    override func checkAndRequestPermission(completion: @escaping (TreePermissionResult) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.handleStatus(status: settings.authorizationStatus, completion: completion)
            }
        }
    }
    
    private func handleStatus(status: UNAuthorizationStatus, completion: @escaping (TreePermissionResult) -> Void) {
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
    
    private func handleNotDetermined(completion: @escaping (TreePermissionResult) -> Void) {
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
    
    private func handleDenied(completion: @escaping (TreePermissionResult) -> Void) {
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
    
    private func requestSystem(completion: @escaping (TreePermissionResult) -> Void) {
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

// MARK: - 树结构构建器
class TreeChainBuilder {
    private var rootNode: TreeBaseNode?
    private var currentNode: TreeBaseNode?
    private var globalCondition: TreeConditionHandler?
    
    func setRoot(_ node: TreeBaseNode) -> TreeChainBuilder {
        self.rootNode = node
        self.currentNode = node
        return self
    }
    
    func addCamera(config: PermissionRequestConfig = PermissionRequestConfig()) -> TreeChainBuilder {
        let node = TreeCameraNode(config: config)
        addNode(node)
        return self
    }
    
    func addLocation(config: PermissionRequestConfig = PermissionRequestConfig()) -> TreeChainBuilder {
        let node = TreeLocationNode(config: config)
        addNode(node)
        return self
    }
    
    func addNotification(config: PermissionRequestConfig = PermissionRequestConfig()) -> TreeChainBuilder {
        let node = TreeNotificationNode(config: config)
        addNode(node)
        return self
    }
    
    func addNode(_ node: TreeBaseNode) -> TreeChainBuilder {
        if let current = currentNode {
            current.branches.append(node)
            currentNode = node
        } else {
            rootNode = node
            currentNode = node
        }
        return self
    }
    
    func addBranch(_ node: TreeBaseNode) -> TreeChainBuilder {
        if let current = currentNode {
            current.branches.append(node)
        }
        return self
    }
    
    func addBranchAt(index: Int, _ node: TreeBaseNode) -> TreeChainBuilder {
        if let current = currentNode, index >= 0 && index <= current.branches.count {
            current.branches.insert(node, at: index)
        }
        return self
    }
    
    func setGlobalCondition(_ condition: @escaping TreeConditionHandler) -> TreeChainBuilder {
        self.globalCondition = condition
        applyConditionToAll(rootNode)
        return self
    }
    
    func setCondition(_ condition: @escaping TreeConditionHandler) -> TreeChainBuilder {
        if let current = currentNode {
            current.conditionHandler = condition
        }
        return self
    }
    
    private func applyConditionToAll(_ node: TreeChainNode?) {
        guard let node = node, let condition = globalCondition else { return }
        
        if let treeNode = node as? TreeBaseNode {
            treeNode.conditionHandler = condition
            for branch in treeNode.branches {
                applyConditionToAll(branch)
            }
        }
    }
    
    func build() -> TreeChainNode? {
        return rootNode
    }
}

// MARK: - 树结构执行器
class TreeChainExecutor {
    private let rootNode: TreeChainNode?
    private var results: [TreeChainNodeResult] = []
    
    init(node: TreeChainNode?) {
        self.rootNode = node
    }
    
    func execute(completion: @escaping TreeCompletionHandler) {
        guard let node = rootNode else {
            completion([])
            return
        }
        
        results.removeAll()
        let context = TreeChainContext()
        
        executeNode(node, context: context) { [weak self] finalResult in
            DispatchQueue.main.async {
                completion(self?.results ?? [])
            }
        }
    }
    
    private func executeNode(_ node: TreeChainNode, context: TreeChainContext, completion: @escaping (TreePermissionResult) -> Void) {
        node.handle(context: context) { [weak self] result in
            guard let self = self else { return }
            
            let nodeResult = TreeChainNodeResult(
                permissionType: context.previousPermissionType ?? node.permissionType,
                result: result,
                context: context
            )
            self.results.append(nodeResult)
            
            if !context.shouldStop, let treeNode = node as? TreeBaseNode, !treeNode.branches.isEmpty {
                let nextNode = treeNode.branches[0]
                self.executeNode(nextNode, context: context, completion: completion)
            } else {
                completion(result)
            }
        }
    }
}

// MARK: - 便捷使用方法
extension TreeChainBuilder {
    static func start() -> TreeChainBuilder {
        return TreeChainBuilder()
    }
    
    func execute(completion: @escaping TreeCompletionHandler) {
        let node = build()
        let executor = TreeChainExecutor(node: node)
        executor.execute(completion: completion)
    }
}
