//
//  Coordinator.swift
//  baseAndEx
//
//  Created by wb-zhaozhihui on 2026/3/9.
//
//  基本用法：
//  // 在 AppDelegate 中初始化
//  AppCoordinator.shared.setup(window: window)
//
//  // 启动定时器
//  AppCoordinator.shared.startTimer(type: .refresh, interval: 5.0)
//
//  // 启动自定义定时器
//  let customTimer = TimerType.custom("gameTimer")
//  AppCoordinator.shared.startTimer(type: customTimer, interval: 0.1)
//
//  // 在 ViewController 中绑定
//  AppCoordinator.shared.bindTimer(type: .refresh, target: self) { [weak self] in
//      self?.updateUI()
//  }
//
//  // 移除绑定
//  AppCoordinator.shared.unbindTimer(type: .refresh, target: self)
//
//  // 页面导航
//  AppCoordinator.shared.navigateToViewController(nextVC)
//

import Foundation
import UIKit

// MARK: - 应用协调器（单例）
class AppCoordinator {
    static let shared = AppCoordinator()
    
    private var window: UIWindow?
    private var timerBindings: [String: [WeakTimerBinding]] = [:]
    
    private init() {}
    
    // MARK: - 生命周期管理
    func setup(window: UIWindow) {
        self.window = window
        window.makeKeyAndVisible()
    }
    
    // MARK: - 定时器管理
    func startTimer(type: TimerType, interval: TimeInterval) {
        TimerManager.shared.startTimer(type: type, interval: interval) { [weak self] in
            self?.notifyBindings(type: type)
        }
    }
    
    func stopTimer(type: TimerType) {
        TimerManager.shared.stopTimer(type: type)
    }
    
    func stopAllTimers() {
        TimerManager.shared.stopAllTimers()
    }
    
    // MARK: - UI 绑定管理
    func bindTimer(type: TimerType, target: AnyObject, handler: @escaping () -> Void) {
        let identifier = type.identifier
        if timerBindings[identifier] == nil {
            timerBindings[identifier] = []
        }
        
        let binding = WeakTimerBinding(target: target, handler: handler)
        timerBindings[identifier]?.append(binding)
    }
    
    func unbindTimer(type: TimerType, target: AnyObject) {
        let identifier = type.identifier
        if var bindings = timerBindings[identifier] {
            bindings.removeAll { $0.target === target }
            if bindings.isEmpty {
                timerBindings.removeValue(forKey: identifier)
            } else {
                timerBindings[identifier] = bindings
            }
        }
    }
    
    func unbindAllTimers(target: AnyObject) {
        for (identifier, bindings) in timerBindings {
            var filteredBindings = bindings.filter { $0.target !== target }
            if filteredBindings.isEmpty {
                timerBindings.removeValue(forKey: identifier)
            } else {
                timerBindings[identifier] = filteredBindings
            }
        }
    }
    
    private func notifyBindings(type: TimerType) {
        let identifier = type.identifier
        if let bindings = timerBindings[identifier] {
            var validBindings: [WeakTimerBinding] = []
            
            for binding in bindings {
                if binding.target != nil {
                    binding.handler()
                    validBindings.append(binding)
                }
            }
            
            if validBindings.isEmpty {
                timerBindings.removeValue(forKey: identifier)
            } else {
                timerBindings[identifier] = validBindings
            }
        }
    }
    
    // MARK: - 页面导航
    func navigateToViewController(_ viewController: UIViewController, animated: Bool = true) {
        if let navigationController = window?.rootViewController as? UINavigationController {
            navigationController.pushViewController(viewController, animated: animated)
        }
    }
    
    func presentViewController(_ viewController: UIViewController, animated: Bool = true, completion: (() -> Void)? = nil) {
        if let rootViewController = window?.rootViewController {
            rootViewController.present(viewController, animated: animated, completion: completion)
        }
    }
    
    func dismiss(animated: Bool = true, completion: (() -> Void)? = nil) {
        if let rootViewController = window?.rootViewController {
            rootViewController.dismiss(animated: animated, completion: completion)
        }
    }
    
    // MARK: - 全局事件
    func postEvent(_ event: String, userInfo: [String: Any]? = nil) {
        NotificationCenter.default.post(name: Notification.Name(event), object: nil, userInfo: userInfo)
    }
    
    func addEventListener(_ event: String, observer: Any, selector: Selector) {
        NotificationCenter.default.addObserver(observer, selector: selector, name: Notification.Name(event), object: nil)
    }
    
    func removeEventListener(_ event: String, observer: Any) {
        NotificationCenter.default.removeObserver(observer, name: Notification.Name(event), object: nil)
    }
}

// MARK: - 弱引用绑定
private class WeakTimerBinding {
    weak var target: AnyObject?
    let handler: () -> Void
    
    init(target: AnyObject, handler: @escaping () -> Void) {
        self.target = target
        self.handler = handler
    }
}

// MARK: - 便捷使用
class AppCoordinatorHelper {
    static let shared = AppCoordinatorHelper()
    
    private let appCoordinator = AppCoordinator.shared
    
    private init() {}
    
    // MARK: - 定时器操作
    func startTimer(type: TimerType, interval: TimeInterval) {
        appCoordinator.startTimer(type: type, interval: interval)
    }
    
    func stopTimer(type: TimerType) {
        appCoordinator.stopTimer(type: type)
    }
    
    func stopAllTimers() {
        appCoordinator.stopAllTimers()
    }
    
    // MARK: - UI 绑定
    func bindTimer(type: TimerType, target: AnyObject, handler: @escaping () -> Void) {
        appCoordinator.bindTimer(type: type, target: target, handler: handler)
    }
    
    func unbindTimer(type: TimerType, target: AnyObject) {
        appCoordinator.unbindTimer(type: type, target: target)
    }
    
    func unbindAllTimers(target: AnyObject) {
        appCoordinator.unbindAllTimers(target: target)
    }
    
    // MARK: - 全局导航
    func navigateToViewController(_ viewController: UIViewController, animated: Bool = true) {
        appCoordinator.navigateToViewController(viewController, animated: animated)
    }
    
    func presentViewController(_ viewController: UIViewController, animated: Bool = true, completion: (() -> Void)? = nil) {
        appCoordinator.presentViewController(viewController, animated: animated, completion: completion)
    }
    
    func dismiss(animated: Bool = true, completion: (() -> Void)? = nil) {
        appCoordinator.dismiss(animated: animated, completion: completion)
    }
}
