//
//  GCDTimerManager.swift
//  baseAndEx
//
//  Created by wb-zhaozhihui on 2026/3/9.
//
//  基本用法：
//  // 创建倒计时器实例（使用工厂）
//  let countdownTimer = GCDCountdownTimerFactory.createCountdownTimer(
//      totalTime: 60,
//      updateInterval: 1.0,
//      strategy: DefaultCountdownStrategy(
//          progressHandler: { remaining, total in
//              // 进度更新
//          },
//          completion: {
//              // 倒计时完成
//          }
//      )
//  )
//
//  // 启动倒计时
//  countdownTimer.start()
//
//  // 暂停倒计时
//  countdownTimer.pause()
//
//  // 恢复倒计时
//  countdownTimer.resume()
//
//  // 停止倒计时
//  countdownTimer.stop()
//

import Foundation
import UIKit

// MARK: - 定时器类型枚举
enum GCDTimerType {
    case countdown       // 倒计时
    case gameTimer       // 游戏计时器
    case levelTimer      // 关卡计时器
    case enemySpawn      // 敌人生成计时器
    case powerUp         // 道具计时器
    case scoreUpdate     // 分数更新计时器
    case animation       // 动画计时器
    case networkRetry    // 网络重试计时器
    case locationPoll    // 位置轮询计时器
    case custom(String)  // 自定义类型
    
    var identifier: String {
            switch self {
            case .countdown:
                return "countdown"
            case .gameTimer:
                return "gameTimer"
            case .levelTimer:
                return "levelTimer"
            case .enemySpawn:
                return "enemySpawn"
            case .powerUp:
                return "powerUp"
            case .scoreUpdate:
                return "scoreUpdate"
            case .animation:
                return "animation"
            case .networkRetry:
                return "networkRetry"
            case .locationPoll:
                return "locationPoll"
            case .custom(let value):
                return value
            }
        }
}

// MARK: - 定时器类型扩展
extension GCDTimerType {
    var isCustom: Bool {
        switch self {
        case .custom:
            return true
        default:
            return false
        }
    }
    
    var customValue: String? {
        switch self {
        case .custom(let value):
            return value
        default:
            return nil
        }
    }
}

// MARK: - 定时器状态枚举
enum GCDTimerState {
    case idle       // 空闲
    case running    // 运行中
    case paused     // 已暂停
    case stopped    // 已停止
}

// MARK: - 定时器协议（适配器模式）
protocol GCDTimerProtocol {
    var state: GCDTimerState { get }
    var remainingTime: TimeInterval { get }
    var totalTime: TimeInterval { get }
    func start()
    func pause()
    func resume()
    func stop()
    func reset()
    func isRunning() -> Bool
    func isPaused() -> Bool
}

// MARK: - 倒计时回调策略（策略模式）
protocol CountdownCallbackStrategy {
    func executeProgress(remaining: TimeInterval, total: TimeInterval)
    func executeCompletion()
}

// MARK: - 默认倒计时策略实现
class DefaultCountdownStrategy: CountdownCallbackStrategy {
    private let progressHandler: ((TimeInterval, TimeInterval) -> Void)?
    private let completion: (() -> Void)?
    
    init(progressHandler: ((TimeInterval, TimeInterval) -> Void)? = nil, completion: (() -> Void)? = nil) {
        self.progressHandler = progressHandler
        self.completion = completion
    }
    
    func executeProgress(remaining: TimeInterval, total: TimeInterval) {
        progressHandler?(remaining, total)
    }
    
    func executeCompletion() {
        completion?()
    }
}

// MARK: - 倒计时器工厂协议（工厂模式）
protocol CountdownTimerFactory {
    static func createCountdownTimer(totalTime: TimeInterval, updateInterval: TimeInterval, strategy: CountdownCallbackStrategy) -> GCDTimerProtocol
}

// MARK: - GCD 倒计时器实现
class GCDCountdownTimer: GCDTimerProtocol {
    private var timer: DispatchSourceTimer?
    private let queue = DispatchQueue(label: "com.baseAndEx.countdownTimer")
    
    private(set) var state: GCDTimerState = .idle
    private(set) var remainingTime: TimeInterval = 0
    private(set) var totalTime: TimeInterval = 0
    private let updateInterval: TimeInterval
    private let strategy: CountdownCallbackStrategy
    
    init(totalTime: TimeInterval, updateInterval: TimeInterval, strategy: CountdownCallbackStrategy) {
        self.totalTime = totalTime
        self.remainingTime = totalTime
        self.updateInterval = updateInterval
        self.strategy = strategy
    }
    
    func start() {
        guard state == .idle || state == .stopped else { return }
        
        state = .running
        timer = DispatchSource.makeTimerSource(queue: queue)
        timer?.schedule(deadline: .now() + updateInterval, repeating: updateInterval)
        
        timer?.setEventHandler { [weak self] in
            guard let self = self else { return }
            
            self.remainingTime -= self.updateInterval
            
            if self.remainingTime <= 0 {
                self.remainingTime = 0
                
                DispatchQueue.main.async {
                    self.strategy.executeProgress(remaining: self.remainingTime, total: self.totalTime)
                    self.strategy.executeCompletion()
                }
                
                self.stop()
            } else {
                DispatchQueue.main.async {
                    self.strategy.executeProgress(remaining: self.remainingTime, total: self.totalTime)
                }
            }
        }
        
        timer?.resume()
    }
    
    func pause() {
        guard state == .running else { return }
        timer?.suspend()
        state = .paused
    }
    
    func resume() {
        guard state == .paused else { return }
        timer?.resume()
        state = .running
    }
    
    func stop() {
        guard state != .stopped else { return }
        
        timer?.cancel()
        timer = nil
        state = .stopped
    }
    
    func reset() {
        stop()
        remainingTime = totalTime
        state = .idle
    }
    
    func isRunning() -> Bool {
        return state == .running
    }
    
    func isPaused() -> Bool {
        return state == .paused
    }
}

// MARK: - GCD 倒计时器工厂实现
class GCDCountdownTimerFactory: CountdownTimerFactory {
    static func createCountdownTimer(totalTime: TimeInterval, updateInterval: TimeInterval, strategy: CountdownCallbackStrategy) -> GCDTimerProtocol {
        return GCDCountdownTimer(totalTime: totalTime, updateInterval: updateInterval, strategy: strategy)
    }
}

// MARK: - 倒计时器信息结构体
struct GCDCountdownTimerInfo {
    let timer: GCDTimerProtocol
    var type: GCDTimerType
}

// MARK: - GCD 定时器管理器
class GCDTimerManager {
    static let shared = GCDTimerManager()
    
    private var countdownTimers: [String: GCDCountdownTimerInfo] = [:]
    private let queue = DispatchQueue(label: "com.baseAndEx.gcdTimerManager", qos: .userInteractive)
    
    private init() {}
    
    // MARK: - 倒计时器操作
    func startCountdown(type: GCDTimerType, totalTime: TimeInterval, updateInterval: TimeInterval = 1.0, progressHandler: ((TimeInterval, TimeInterval) -> Void)? = nil, completion: (() -> Void)? = nil) {
        let identifier = type.identifier
        
        queue.async {
            // 先停止之前的倒计时器
            self.stopCountdown(type: type)
            
            // 创建倒计时器（使用工厂和策略）
            let strategy = DefaultCountdownStrategy(progressHandler: progressHandler, completion: completion)
            let countdownTimer = GCDCountdownTimerFactory.createCountdownTimer(
                totalTime: totalTime,
                updateInterval: updateInterval,
                strategy: strategy
            )
            
            // 保存倒计时器信息
            self.countdownTimers[identifier] = GCDCountdownTimerInfo(timer: countdownTimer, type: type)
            
            // 启动倒计时器
            countdownTimer.start()
        }
    }
    
    func stopCountdown(type: GCDTimerType) {
        let identifier = type.identifier
        
        queue.async {
            if let timerInfo = self.countdownTimers.removeValue(forKey: identifier) {
                timerInfo.timer.stop()
            }
        }
    }
    
    func stopAllCountdowns() {
        queue.async {
            let timersToStop = self.countdownTimers
            self.countdownTimers.removeAll()
            
            for timerInfo in timersToStop.values {
                timerInfo.timer.stop()
            }
        }
    }
    
    func pauseCountdown(type: GCDTimerType) {
        let identifier = type.identifier
        
        queue.async {
            self.countdownTimers[identifier]?.timer.pause()
        }
    }
    
    func resumeCountdown(type: GCDTimerType) {
        let identifier = type.identifier
        
        queue.async {
            self.countdownTimers[identifier]?.timer.resume()
        }
    }
    
    func resetCountdown(type: GCDTimerType) {
        let identifier = type.identifier
        
        queue.async {
            self.countdownTimers[identifier]?.timer.reset()
        }
    }
    
    func getCountdownRemainingTime(type: GCDTimerType) -> TimeInterval {
        let identifier = type.identifier
        var remainingTime = TimeInterval(0)
        
        queue.sync {
            remainingTime = self.countdownTimers[identifier]?.timer.remainingTime ?? 0
        }
        
        return remainingTime
    }
    
    func getCountdownTotalTime(type: GCDTimerType) -> TimeInterval {
        let identifier = type.identifier
        var totalTime = TimeInterval(0)
        
        queue.sync {
            totalTime = self.countdownTimers[identifier]?.timer.totalTime ?? 0
        }
        
        return totalTime
    }
    
    func isCountdownRunning(type: GCDTimerType) -> Bool {
        let identifier = type.identifier
        var isRunning = false
        
        queue.sync {
            isRunning = self.countdownTimers[identifier]?.timer.isRunning() ?? false
        }
        
        return isRunning
    }
    
    func isCountdownPaused(type: GCDTimerType) -> Bool {
        let identifier = type.identifier
        var isPaused = false
        
        queue.sync {
            isPaused = self.countdownTimers[identifier]?.timer.isPaused() ?? false
        }
        
        return isPaused
    }
    
    func getCountdownState(type: GCDTimerType) -> GCDTimerState {
        let identifier = type.identifier
        var state = GCDTimerState.idle
        
        queue.sync {
            state = self.countdownTimers[identifier]?.timer.state ?? .idle
        }
        
        return state
    }
}

// MARK: - GCD 应用协调器（单例）
class GCDAppCoordinator {
    static let shared = GCDAppCoordinator()
    
    private var window: UIWindow?
    private let queue = DispatchQueue(label: "com.baseAndEx.gcdAppCoordinator")
    
    private init() {}
    
    // MARK: - 生命周期管理
    func setup(window: UIWindow) {
        self.window = window
        window.makeKeyAndVisible()
    }
    
    // MARK: - 倒计时器管理
    func startCountdown(type: GCDTimerType, totalTime: TimeInterval, updateInterval: TimeInterval = 1.0, progressHandler: ((TimeInterval, TimeInterval) -> Void)? = nil, completion: (() -> Void)? = nil) {
        GCDTimerManager.shared.startCountdown(type: type, totalTime: totalTime, updateInterval: updateInterval, progressHandler: progressHandler, completion: completion)
    }
    
    func stopCountdown(type: GCDTimerType) {
        GCDTimerManager.shared.stopCountdown(type: type)
    }
    
    func stopAllCountdowns() {
        GCDTimerManager.shared.stopAllCountdowns()
    }
    
    func pauseCountdown(type: GCDTimerType) {
        GCDTimerManager.shared.pauseCountdown(type: type)
    }
    
    func resumeCountdown(type: GCDTimerType) {
        GCDTimerManager.shared.resumeCountdown(type: type)
    }
    
    func resetCountdown(type: GCDTimerType) {
        GCDTimerManager.shared.resetCountdown(type: type)
    }
    
    func getCountdownRemainingTime(type: GCDTimerType) -> TimeInterval {
        return GCDTimerManager.shared.getCountdownRemainingTime(type: type)
    }
    
    func getCountdownTotalTime(type: GCDTimerType) -> TimeInterval {
        return GCDTimerManager.shared.getCountdownTotalTime(type: type)
    }
    
    func isCountdownRunning(type: GCDTimerType) -> Bool {
        return GCDTimerManager.shared.isCountdownRunning(type: type)
    }
    
    func isCountdownPaused(type: GCDTimerType) -> Bool {
        return GCDTimerManager.shared.isCountdownPaused(type: type)
    }
    
    func getCountdownState(type: GCDTimerType) -> GCDTimerState {
        return GCDTimerManager.shared.getCountdownState(type: type)
    }
    
    // MARK: - 页面导航
    func navigateToViewController(_ viewController: UIViewController, animated: Bool = true) {
        DispatchQueue.main.async {
            if let navigationController = self.window?.rootViewController as? UINavigationController {
                navigationController.pushViewController(viewController, animated: animated)
            }
        }
    }
    
    func presentViewController(_ viewController: UIViewController, animated: Bool = true, completion: (() -> Void)? = nil) {
        DispatchQueue.main.async {
            if let rootViewController = self.window?.rootViewController {
                rootViewController.present(viewController, animated: animated, completion: completion)
            }
        }
    }
    
    func dismiss(animated: Bool = true, completion: (() -> Void)? = nil) {
        DispatchQueue.main.async {
            if let rootViewController = self.window?.rootViewController {
                rootViewController.dismiss(animated: animated, completion: completion)
            }
        }
    }
}
