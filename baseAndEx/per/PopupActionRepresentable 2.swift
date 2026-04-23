//
//  PopupActionRepresentable 2.swift
//  baseAndEx
//
//  Created by wb-zhaozhihui on 2026/3/11.
//


import UIKit

// MARK: - 1. 核心协议定义
protocol PopupActionRepresentable {
    var id: String { get }
    var title: String { get }
}

// MARK: - 2. 关闭原因枚举
enum PopupDismissReason<Action: PopupActionRepresentable> {
    case tapBackground
    case tapClose
    case action(Action)
    case programmatic
    
    var description: String {
        switch self {
        case .tapBackground: return "点击背景关闭"
        case .tapClose: return "点击关闭按钮"
        case .action(let action): return "点击动作: \(action.title)"
        case .programmatic: return "代码关闭"
        }
    }
}

// MARK: - 3. 类型擦除的关闭原因
/// 用于在协议中传递的擦除类型版本
struct AnyPopupDismissReason {
    let reasonType: String
    let description: String
    let actionId: String?
    let actionTitle: String?
    
    init<Action: PopupActionRepresentable>(_ reason: PopupDismissReason<Action>) {
        self.description = reason.description
        
        switch reason {
        case .tapBackground:
            self.reasonType = "tapBackground"
            self.actionId = nil
            self.actionTitle = nil
        case .tapClose:
            self.reasonType = "tapClose"
            self.actionId = nil
            self.actionTitle = nil
        case .action(let action):
            self.reasonType = "action"
            self.actionId = action.id
            self.actionTitle = action.title
        case .programmatic:
            self.reasonType = "programmatic"
            self.actionId = nil
            self.actionTitle = nil
        }
    }
}

// MARK: - 4. 弹窗配置协议（不使用关联类型）
protocol PopupConfigurable: AnyObject {
    // 基本属性
    var contentView: UIView { get }
    var dismissOnBackgroundTap: Bool { get }
    var animationDuration: TimeInterval { get }
    
    // 生命周期方法
    func updateContent()
    func willShow()
    func didShow()
    
    // 使用类型擦除的闭包
    var dismissCompletion: ((AnyPopupDismissReason) -> Void)? { get set }
    var willDismiss: ((AnyPopupDismissReason) -> Bool)? { get set }
}

// MARK: - 5. 协议默认实现
extension PopupConfigurable {
    var dismissOnBackgroundTap: Bool { false }
    var animationDuration: TimeInterval { 0.25 }
    
    func updateContent() {}
    func willShow() {}
    func didShow() {}
}

// MARK: - 6. 弹窗基类
class BasePopupView: UIView {
    
    // MARK: - UI Components
    private lazy var backgroundView: UIView = {
        let view = UIView()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        view.alpha = 0
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleBackgroundTap))
        view.addGestureRecognizer(tap)
        view.isUserInteractionEnabled = true
        return view
    }()
    
    private lazy var containerView: UIView = {
        let view = UIView()
        view.backgroundColor = .white
        view.layer.cornerRadius = 16
        view.clipsToBounds = true
        view.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
        return view
    }()
    
    private lazy var closeButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        button.tintColor = .gray
        button.addTarget(self, action: #selector(handleCloseButtonTap), for: .touchUpInside)
        button.isHidden = true
        return button
    }()
    
    // MARK: - Properties
    private weak var configurator: PopupConfigurable?
    private var contentViewConstraints: [NSLayoutConstraint] = []
    
    // MARK: - Initialization
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupBaseUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Public Configuration
    func configure(with configurator: PopupConfigurable) {
        self.configurator = configurator
        configurator.updateContent()
        setupContent(configurator.contentView)
    }
    
    // MARK: - Private Setup
    private func setupBaseUI() {
        backgroundColor = .clear
        
        addSubview(backgroundView)
        addSubview(containerView)
        containerView.addSubview(closeButton)
        
        subviews.forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        containerView.subviews.forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        
        NSLayoutConstraint.activate([
            backgroundView.topAnchor.constraint(equalTo: topAnchor),
            backgroundView.leadingAnchor.constraint(equalTo: leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: trailingAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: bottomAnchor),
            
            containerView.centerXAnchor.constraint(equalTo: centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: centerYAnchor),
            containerView.widthAnchor.constraint(lessThanOrEqualTo: widthAnchor, constant: -80),
            containerView.widthAnchor.constraint(greaterThanOrEqualToConstant: 200),
            
            closeButton.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 8),
            closeButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -8),
            closeButton.widthAnchor.constraint(equalToConstant: 30),
            closeButton.heightAnchor.constraint(equalToConstant: 30)
        ])
    }
    
    private func setupContent(_ content: UIView) {
        contentViewConstraints.forEach { $0.isActive = false }
        containerView.subviews
            .filter { $0 != closeButton }
            .forEach { $0.removeFromSuperview() }
        
        content.translatesAutoresizingMaskIntoConstraints = false
        containerView.insertSubview(content, belowSubview: closeButton)
        
        contentViewConstraints = [
            content.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 16),
            content.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),
            content.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -16)
        ]
        
        NSLayoutConstraint.activate(contentViewConstraints)
    }
    
    // MARK: - Public Methods
    func show(in superview: UIView) {
        superview.addSubview(self)
        frame = superview.bounds
        translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            topAnchor.constraint(equalTo: superview.topAnchor),
            leadingAnchor.constraint(equalTo: superview.leadingAnchor),
            trailingAnchor.constraint(equalTo: superview.trailingAnchor),
            bottomAnchor.constraint(equalTo: superview.bottomAnchor)
        ])
        
        configurator?.willShow()
        
        let duration = configurator?.animationDuration ?? 0.25
        UIView.animate(withDuration: duration, animations: {
            self.backgroundView.alpha = 1.0
            self.containerView.transform = .identity
        }) { _ in
            self.configurator?.didShow()
        }
    }
    
    func hide(reason: AnyPopupDismissReason) {
        if let shouldDismiss = configurator?.willDismiss?(reason), !shouldDismiss {
            print("⚠️ 弹窗关闭被阻止: \(reason.description)")
            return
        }
        
        let duration = configurator?.animationDuration ?? 0.25
        UIView.animate(withDuration: duration, animations: {
            self.backgroundView.alpha = 0
            self.containerView.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
        }) { _ in
            self.removeFromSuperview()
            self.configurator?.dismissCompletion?(reason)
        }
    }
    
    // MARK: - Actions
    @objc private func handleBackgroundTap() {
        guard let configurator = configurator else { return }
        if configurator.dismissOnBackgroundTap {
            hide(reason: AnyPopupDismissReason(PopupDismissReason<AnyPopupAction>.tapBackground))
        }
    }
    
    @objc private func handleCloseButtonTap() {
        hide(reason: AnyPopupDismissReason(PopupDismissReason<AnyPopupAction>.tapClose))
    }
}

// MARK: - 7. 辅助类型
/// 用于默认情况的通用动作类型
enum AnyPopupAction: String, PopupActionRepresentable {
    case none
    
    var id: String { rawValue }
    var title: String { "" }
}

// MARK: - 8. 具体弹窗示例
enum SharePopupAction: String, PopupActionRepresentable {
    case wechat = "wechat"
    case moments = "moments"
    case qq = "qq"
    case copyLink = "copy"
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
        case .wechat: return "微信"
        case .moments: return "朋友圈"
        case .qq: return "QQ"
        case .copyLink: return "复制链接"
        }
    }
}

class SharePopupView: BasePopupView, PopupConfigurable {
    
    private let shareURL: String
    private let shareTitle: String
    private let actions: [SharePopupAction] = [.wechat, .moments, .qq, .copyLink]
    
    var dismissOnBackgroundTap: Bool { true }
    var dismissCompletion: ((AnyPopupDismissReason) -> Void)?
    var willDismiss: ((AnyPopupDismissReason) -> Bool)?
    
    lazy var contentView: UIView = {
        let mainStack = UIStackView()
        mainStack.axis = .vertical
        mainStack.spacing = 20
        mainStack.layoutMargins = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        mainStack.isLayoutMarginsRelativeArrangement = true
        
        let titleLabel = UILabel()
        titleLabel.text = "分享到"
        titleLabel.font = .boldSystemFont(ofSize: 18)
        titleLabel.textAlignment = .center
        
        let buttonStack = UIStackView()
        buttonStack.axis = .horizontal
        buttonStack.spacing = 16
        buttonStack.distribution = .fillEqually
        
        for action in actions {
            let button = createActionButton(for: action)
            buttonStack.addArrangedSubview(button)
        }
        
        mainStack.addArrangedSubview(titleLabel)
        mainStack.addArrangedSubview(buttonStack)
        
        return mainStack
    }()
    
    init(shareURL: String, shareTitle: String) {
        self.shareURL = shareURL
        self.shareTitle = shareTitle
        super.init(frame: .zero)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func createActionButton(for action: SharePopupAction) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(action.title, for: .normal)
        button.tag = actions.firstIndex(of: action) ?? 0
        button.addTarget(self, action: #selector(actionButtonTapped(_:)), for: .touchUpInside)
        return button
    }
    
    @objc private func actionButtonTapped(_ sender: UIButton) {
        guard sender.tag < actions.count else { return }
        let action = actions[sender.tag]
        let reason = PopupDismissReason<SharePopupAction>.action(action)
        hide(reason: AnyPopupDismissReason(reason))
    }
}

// MARK: - 9. 使用示例
class ViewController: UIViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
    }
    
    @IBAction func showSharePopup() {
        let sharePopup = SharePopupView(
            shareURL: "https://example.com",
            shareTitle: "超值商品"
        )
        
        sharePopup.configure(with: sharePopup)
        
        sharePopup.willDismiss = { reason in
            print("准备关闭: \(reason.description)")
            if reason.actionId == "copyLink" {
                return false // 阻止复制链接时关闭
            }
            return true
        }
        
        sharePopup.dismissCompletion = { reason in
            print("已关闭: \(reason.description)")
            
            if let actionId = reason.actionId {
                switch actionId {
                case "wechat":
                    print("分享到微信")
                case "moments":
                    print("分享到朋友圈")
                case "qq":
                    print("分享到QQ")
                case "copyLink":
                    print("复制链接")
                    UIPasteboard.general.string = sharePopup.shareURL
                default:
                    break
                }
            }
        }
        
        sharePopup.show(in: view)
    }
}