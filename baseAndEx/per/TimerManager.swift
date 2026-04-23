//
//  TimerManager.swift
//  baseAndEx
//
//  Created by wb-zhaozhihui on 2026/3/9.
//
//  基本用法：
//  // 启动定时器
//  AppCoordinator.shared.startTimer(type: .refresh, interval: 5.0)
//  
//  // 启动自定义定时器
//  AppCoordinator.shared.startTimer(type: .gameTimer, interval: 0.1)
//  
//  // 绑定UI
//  AppCoordinator.shared.bindTimer(type: .refresh, target: self) {
//      // 更新UI
//  }
//
//  // 停止定时器
//  AppCoordinator.shared.stopTimer(type: .refresh)
//

import Foundation

// MARK: - 定时器类型枚举
enum TimerType {
    
    case refresh         // 刷新
    case countdown       // 倒计时
    case networkCheck    // 网络检查
    case locationUpdate  // 位置更新
    case custom(String)  // 自定义类型
    
    var identifier: String {
        switch self {
        case .refresh:
            return "refresh"
        case .countdown:
            return "countdown"
        case .networkCheck:
            return "networkCheck"
        case .locationUpdate:
            return "locationUpdate"
        case .custom(let value):
            return value
        }
    }
    var rawValue: String {
        switch self {
        case .refresh:
            return "refresh"
        case .countdown:
            return "countdown"
        case .networkCheck:
            return "networkCheck"
        case .locationUpdate:
            return "locationUpdate"
        case .custom(let value):
            return value
        }
    }
}

// MARK: - 定时器类型扩展
extension TimerType {
    // 常用自定义定时器
    static let gameTimer = TimerType.custom("gameTimer")
    static let levelTimer = TimerType.custom("levelTimer")
    static let enemySpawn = TimerType.custom("enemySpawn")
    static let powerUp = TimerType.custom("powerUp")
    static let scoreUpdate = TimerType.custom("scoreUpdate")
    static let animation = TimerType.custom("animation")
    static let networkRetry = TimerType.custom("networkRetry")
    static let locationPoll = TimerType.custom("locationPoll")
    
    // 检查是否是自定义类型
    var isCustom: Bool {
        switch self {
        case .custom:
            return true
        default:
            return false
        }
    }
    
    // 获取自定义值（如果是自定义类型）
    var customValue: String? {
        switch self {
        case .custom(let value):
            return value
        default:
            return nil
        }
    }
}

// MARK: - 定时器管理器
class TimerManager {
    static let shared = TimerManager()
    
    private var timers: [String: Timer] = [:]
    private var callbacks: [String: () -> Void] = [:]
    
    private init() {}
    
    // MARK: - 定时器操作
    func startTimer(type: TimerType, interval: TimeInterval, repeats: Bool = true, callback: @escaping () -> Void) {
        let identifier = type.identifier
        // 先停止之前的定时器
        stopTimer(type: type)
        
        // 保存回调
        callbacks[identifier] = callback
        
        // 创建并启动定时器
        let timer = Timer(timeInterval: interval, repeats: repeats) { [weak self] _ in
            callback()
        }
        RunLoop.main.add(timer, forMode: .common)
        timers[identifier] = timer
    }
    
    func stopTimer(type: TimerType) {
        let identifier = type.identifier
        if let timer = timers[identifier] {
            timer.invalidate()
            timers.removeValue(forKey: identifier)
            callbacks.removeValue(forKey: identifier)
        }
    }
    
    func stopAllTimers() {
        for timer in timers.values {
            timer.invalidate()
        }
        timers.removeAll()
        callbacks.removeAll()
    }
    
    func isTimerRunning(type: TimerType) -> Bool {
        let identifier = type.identifier
        return timers[identifier] != nil
    }
    
    // MARK: - 便捷方法
    func startOneShotTimer(type: TimerType, interval: TimeInterval, completion: @escaping () -> Void) {
        let identifier = type.identifier
        stopTimer(type: type)
        
        let timer = Timer(timeInterval: interval, repeats: false) { [weak self] _ in
            completion()
            self?.timers.removeValue(forKey: identifier)
            self?.callbacks.removeValue(forKey: identifier)
        }
        RunLoop.main.add(timer, forMode: .common)
        timers[identifier] = timer
    }
}

// MARK: - 倒计时器
class CountdownTimer {
    private var timer: Timer?
    private var remainingTime: TimeInterval
    private let totalTime: TimeInterval
    private let updateInterval: TimeInterval
    private let completion: (() -> Void)?
    private let progressHandler: ((TimeInterval, TimeInterval) -> Void)?
    
    init(totalTime: TimeInterval, updateInterval: TimeInterval = 1.0, progressHandler: ((TimeInterval, TimeInterval) -> Void)? = nil, completion: (() -> Void)? = nil) {
        self.totalTime = totalTime
        self.remainingTime = totalTime
        self.updateInterval = updateInterval
        self.progressHandler = progressHandler
        self.completion = completion
    }
    
    func start() {
        stop()
        
        timer = Timer.scheduledTimer(withTimeInterval: updateInterval, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            
            self.remainingTime -= self.updateInterval
            
            if self.remainingTime <= 0 {
                self.remainingTime = 0
                self.stop()
                self.completion?()
            }
            
            self.progressHandler?(self.remainingTime, self.totalTime)
        }
    }
    
    func pause() {
        timer?.invalidate()
        timer = nil
    }
    
    func stop() {
        timer?.invalidate()
        timer = nil
        remainingTime = totalTime
    }
    
    func reset() {
        stop()
        remainingTime = totalTime
    }
    
    func getRemainingTime() -> TimeInterval {
        return remainingTime
    }
}
