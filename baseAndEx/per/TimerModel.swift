//
//  TimerModel.swift
//  baseAndEx
//
//  Created by wb-zhaozhihui on 2026/3/31.
//


import UIKit

// MARK: - 模型
struct TimerModel {
    let id: String
    var duration: Int
}

// MARK: - TimerSubscriber
class TimerSubscriber {
    let id: UUID
    let tick: (Int) -> Void

    init(tick: @escaping (Int) -> Void) {
        self.id = UUID()
        self.tick = tick
    }
}

// MARK: - TimerTimerManager
class TimerTimerManager {
    private var timer: Timer?
    private var remainingSeconds: Int = 0
    private var subscribers: [TimerSubscriber] = []

    func start(seconds: Int) {
        remainingSeconds = seconds
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.remainingSeconds > 0 {
                self.remainingSeconds -= 1
                self.subscribers.forEach { $0.tick(self.remainingSeconds) }
            } else {
                self.cancel()
            }
        }
    }

    // 添加订阅，返回 token 用于后续移除
    @discardableResult
    func addSubscriber(tick: @escaping (Int) -> Void) -> UUID {
        let subscriber = TimerSubscriber(tick: tick)
        subscribers.append(subscriber)
        tick(remainingSeconds) // 立即回调一次
        return subscriber.id
    }

    func removeSubscriber(id: UUID) {
        subscribers.removeAll { $0.id == id }
    }

    func cancel() {
        timer?.invalidate()
        timer = nil
        subscribers.removeAll()
    }

    func getRemainingTime() -> Int {
        return remainingSeconds
    }
}

// MARK: - TimerCoordinator（单例管理多个计时器）
class TimerCoordinator {
    static let shared = TimerCoordinator()
    private init() {}

    private var timers: [String: TimerTimerManager] = [:]

    func getOrCreateTimer(id: String, duration: Int) -> TimerTimerManager {
        if let manager = timers[id] {
            return manager
        } else {
            let manager = TimerTimerManager()
            manager.start(seconds: duration)
            timers[id] = manager
            return manager
        }
    }

    func cancelTimer(id: String) {
        timers[id]?.cancel()
        timers.removeValue(forKey: id)
    }
}

// MARK: - UITableViewCell
class TimerCell: UITableViewCell {
    static let identifier = "TimerCell"

    private let timerLabel = UILabel()
    private var subscriberToken: UUID?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        contentView.addSubview(timerLabel)
        timerLabel.frame = CGRect(x: 20, y: 10, width: 150, height: 40)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(model: TimerModel) {
        // 移除上一次订阅
        if let token = subscriberToken {
            let manager = TimerCoordinator.shared.getOrCreateTimer(id: model.id, duration: model.duration)
            manager.removeSubscriber(id: token)
        }

        // 添加新的订阅，闭包弱捕获 self
        let manager = TimerCoordinator.shared.getOrCreateTimer(id: model.id, duration: model.duration)
        subscriberToken = manager.addSubscriber { [weak self] remaining in
            guard let self = self else { return }
            self.timerLabel.text = "\(remaining) 秒"
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        timerLabel.text = ""
        subscriberToken = nil
    }
}

// MARK: - UITableViewController
class TimerViewController: UITableViewController {
    private var models: [TimerModel] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(TimerCell.self, forCellReuseIdentifier: TimerCell.identifier)
        fetchTimers()
    }

    func fetchTimers() {
        // 模拟网络请求返回
        let networkData = [
            TimerModel(id: "timer1", duration: 10),
            TimerModel(id: "timer2", duration: 15),
            TimerModel(id: "timer3", duration: 20)
        ]
        models = networkData

        // 网络返回立即启动计时器
        for model in networkData {
            TimerCoordinator.shared.getOrCreateTimer(id: model.id, duration: model.duration).addSubscriber { timerInt in
                //这里可以做一些非ui类操作
            }
        }

        tableView.reloadData()
    }

    // MARK: UITableView DataSource
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return models.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(withIdentifier: TimerCell.identifier, for: indexPath) as! TimerCell
        let model = models[indexPath.row]
        cell.configure(model: model)
        return cell
    }
}
