////
////  TimerModel 3.swift
////  baseAndEx
////
////  Created by wb-zhaozhihui on 2026/3/31.
////
//
//
//import UIKit
//
//// MARK: - 模型
//struct TimerModel {
//    let id: String
//    var remainingSeconds: Int
//}
//
//// MARK: - TimerManager
//class TimerManager {
//    private var timer: Timer?
//    private var remainingSeconds: Int = 0
//    
//    private var subscribers: [UUID: (Int) -> Void] = [:] // UI/逻辑订阅
//    
//    func start(seconds: Int) {
//        remainingSeconds = seconds
//        timer?.invalidate()
//        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
//            guard let self = self else { return }
//            if self.remainingSeconds > 0 {
//                self.remainingSeconds -= 1
//                self.subscribers.values.forEach { $0(self.remainingSeconds) }
//            } else {
//                self.cancel()
//            }
//        }
//    }
//    
//    @discardableResult
//    func addSubscriber(id: UUID = UUID(), tick: @escaping (Int) -> Void) -> UUID {
//        if subscribers[id] == nil {
//            subscribers[id] = tick
//            tick(remainingSeconds)
//        }
//        return id
//    }
//    
//    func removeSubscriber(id: UUID) {
//        subscribers.removeValue(forKey: id)
//    }
//    
//    func cancel() {
//        timer?.invalidate()
//        timer = nil
//        subscribers.removeAll()
//    }
//    
//    func updateRemainingTime(seconds: Int) {
//        remainingSeconds = seconds
//        subscribers.values.forEach { $0(remainingSeconds) }
//    }
//}
//
//// MARK: - TimerCoordinator
//class TimerCoordinator {
//    static let shared = TimerCoordinator()
//    private init() {}
//    
//    private var timers: [String: TimerManager] = [:]
//    
//    func getOrCreateTimer(id: String, duration: Int) -> TimerManager {
//        if let manager = timers[id] {
//            return manager
//        } else {
//            let manager = TimerManager()
//            manager.start(seconds: duration)
//            timers[id] = manager
//            return manager
//        }
//    }
//    
//    func cancelTimer(id: String) {
//        timers[id]?.cancel()
//        timers.removeValue(forKey: id)
//    }
//}
//
//// MARK: - TimerLogicEvent Protocol
//protocol TimerLogicEvent {
//    var id: UUID { get }
//    var useIndependentTimer: Bool { get } // 是否使用独立 Timer
//    var interval: TimeInterval { get } // 倒计时间隔（独立 Timer 时有效）
//    func start(timerManager: TimerManager)
//    func stop()
//}
//
//// MARK: - TimerLogicEventCoordinator
//class TimerLogicEventCoordinator {
//    static let shared = TimerLogicEventCoordinator()
//    private init() {}
//    
//    private var registeredEvents: [UUID: TimerLogicEvent] = [:]
//    
//    func registerOrReset(event: TimerLogicEvent, timerManager: TimerManager) {
//        if registeredEvents[event.id] != nil {
//            registeredEvents[event.id]?.stop()
//            registeredEvents.removeValue(forKey: event.id)
//        }
//        event.start(timerManager: timerManager)
//        registeredEvents[event.id] = event
//    }
//    
//    func removeAll() {
//        registeredEvents.values.forEach { $0.stop() }
//        registeredEvents.removeAll()
//    }
//}
//
//// MARK: - 混合逻辑事件实现
//class RefreshDataEvent: TimerLogicEvent {
//    let id: UUID = UUID()
//    let useIndependentTimer: Bool
//    let interval: TimeInterval
//    
//    private var independentTimer: Timer?
//    
//    init(useIndependentTimer: Bool = false, interval: TimeInterval = 10) {
//        self.useIndependentTimer = useIndependentTimer
//        self.interval = interval
//    }
//    
//    func start(timerManager: TimerManager) {
//        if useIndependentTimer {
//            startIndependentTimer()
//        } else {
//            startWithTimerManager(timerManager)
//        }
//    }
//    
//    func stop() {
//        independentTimer?.invalidate()
//        independentTimer = nil
//    }
//    
//    // 依赖 TimerManager
//    private func startWithTimerManager(_ manager: TimerManager) {
//        manager.addSubscriber(id: id) { [weak self] remaining in
//            guard let self = self else { return }
//            if remaining == 0 {
//                self.fetchData(timerManager: manager)
//            }
//        }
//    }
//    
//    // 独立 Timer
//    private func startIndependentTimer() {
//        independentTimer?.invalidate()
//        independentTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
//            guard let self = self else { return }
//            self.fetchData(timerManager: nil)
//        }
//    }
//    
//    private func fetchData(timerManager: TimerManager?) {
//        print("逻辑事件: 发起网络刷新")
//        // 模拟网络请求
//        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
//            let newRemaining = 10
//            if let manager = timerManager {
//                manager.updateRemainingTime(seconds: newRemaining)
//                // 网络返回后再次注册逻辑事件
//                TimerLogicEventCoordinator.shared.registerOrReset(event: self, timerManager: manager)
//            }
//        }
//    }
//}
//
//// MARK: - UITableViewCell
//class TimerCell: UITableViewCell {
//    static let identifier = "TimerCell"
//    private let timerLabel = UILabel()
//    private var subscriberToken: UUID?
//    
//    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
//        super.init(style: style, reuseIdentifier: reuseIdentifier)
//        contentView.addSubview(timerLabel)
//        timerLabel.frame = CGRect(x: 20, y: 10, width: 150, height: 40)
//    }
//    
//    required init?(coder: NSCoder) {
//        fatalError("init(coder:) has not been implemented")
//    }
//    
//    func configure(model: TimerModel) {
//        if let token = subscriberToken {
//            let manager = TimerCoordinator.shared.getOrCreateTimer(id: model.id, duration: model.remainingSeconds)
//            manager.removeSubscriber(id: token)
//        }
//        
//        let manager = TimerCoordinator.shared.getOrCreateTimer(id: model.id, duration: model.remainingSeconds)
//        subscriberToken = manager.addSubscriber { [weak self] remaining in
//            guard let self = self else { return }
//            self.timerLabel.text = "\(remaining) 秒"
//        }
//    }
//    
//    override func prepareForReuse() {
//        super.prepareForReuse()
//        timerLabel.text = ""
//        subscriberToken = nil
//    }
//}
//
//// MARK: - UITableViewController
//class TimerViewController: UITableViewController {
//    private var models: [TimerModel] = []
//    
//    override func viewDidLoad() {
//        super.viewDidLoad()
//        tableView.register(TimerCell.self, forCellReuseIdentifier: TimerCell.identifier)
//        fetchTimers()
//    }
//    
//    func fetchTimers() {
//        let networkData = [
//            TimerModel(id: "timer1", remainingSeconds: 10),
//            TimerModel(id: "timer2", remainingSeconds: 15)
//        ]
//        models = networkData
//        
//        for model in networkData {
//            let manager = TimerCoordinator.shared.getOrCreateTimer(id: model.id, duration: model.remainingSeconds)
//            manager.updateRemainingTime(seconds: model.remainingSeconds)
//            
//            // 注册逻辑事件
//            // UI依赖 TimerManager, 逻辑事件可选择独立Timer
//            TimerLogicEventCoordinator.shared.registerOrReset(
//                event: RefreshDataEvent(useIndependentTimer: false),
//                timerManager: manager
//            )
//        }
//        
//        tableView.reloadData()
//    }
//    
//    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
//        return models.count
//    }
//    
//    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
//
//        let cell = tableView.dequeueReusableCell(withIdentifier: TimerCell.identifier, for: indexPath) as! TimerCell
//        let model = models[indexPath.row]
//        cell.configure(model: model)
//        return cell
//    }
//}
