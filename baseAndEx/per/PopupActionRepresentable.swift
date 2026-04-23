////
////  PopupActionRepresentable.swift
////  baseAndEx
////
////  Created by wb-zhaozhihui on 2026/3/11.
////
//
//
//import UIKit
//
//// MARK: - 1. 核心协议定义
///// 所有弹窗动作必须遵守的基础协议
//protocol PopupActionRepresentable {
//    var id: String { get }      // 唯一标识符
//    var title: String { get }    // 显示标题
//}
//
//// MARK: - 2. 关闭原因枚举
///// 泛型关闭原因，关联具体的动作类型
//enum PopupDismissReason<Action: PopupActionRepresentable> {
//    case tapBackground    // 点击背景
//    case tapClose         // 点击关闭按钮
//    case action(Action)   // 点击操作按钮（携带具体动作）
//    case programmatic     // 代码强制关闭
//    
//    var description: String {
//        switch self {
//        case .tapBackground: return "点击背景关闭"
//        case .tapClose: return "点击关闭按钮"
//        case .action(let action): return "点击动作: \(action.title)"
//        case .programmatic: return "代码关闭"
//        }
//    }
//}
//
//// MARK: - 3. 弹窗配置协议
///// 使用关联类型，让每个弹窗子类定义自己的动作类型
//protocol PopupConfigurable: AnyObject {
//    associatedtype Action: PopupActionRepresentable  // 关联类型，必须遵守 PopupActionRepresentable
//    
//    // 基本属性
//    var contentView: UIView { get }
//    var dismissOnBackgroundTap: Bool { get }
//    var animationDuration: TimeInterval { get }
//    
//    // 生命周期方法
//    func updateContent()
//    func willShow()
//    func didShow()
//    
//    // 闭包回调（使用关联类型）
//    var dismissCompletion: ((PopupDismissReason<Action>) -> Void)? { get set }
//    var willDismiss: ((PopupDismissReason<Action>) -> Bool)? { get set }
//}
//
//// MARK: - 4. 协议默认实现
//extension PopupConfigurable {
//    var dismissOnBackgroundTap: Bool { false }
//    var animationDuration: TimeInterval { 0.25 }
//    
//    func updateContent() {}
//    func willShow() {}
//    func didShow() {}
//    
//    var willDismiss: ((PopupDismissReason<Action>) -> Bool)? {
//        get { nil }
//        set {}
//    }
//}
//
//// MARK: - 5. 弹窗基类
///// 泛型基类，关联具体的动作类型
//class BasePopupView<Action: PopupActionRepresentable>: UIView {
//    
//    // MARK: - UI Components
//    private lazy var backgroundView: UIView = {
//        let view = UIView()
//        view.backgroundColor = UIColor.black.withAlphaComponent(0.4)
//        view.alpha = 0
//        let tap = UITapGestureRecognizer(target: self, action: #selector(handleBackgroundTap))
//        view.addGestureRecognizer(tap)
//        view.isUserInteractionEnabled = true
//        return view
//    }()
//    
//    private lazy var containerView: UIView = {
//        let view = UIView()
//        view.backgroundColor = .white
//        view.layer.cornerRadius = 16
//        view.clipsToBounds = true
//        view.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
//        return view
//    }()
//    
//    private lazy var closeButton: UIButton = {
//        let button = UIButton(type: .system)
//        button.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
//        button.tintColor = .gray
//        button.addTarget(self, action: #selector(handleCloseButtonTap), for: .touchUpInside)
//        button.isHidden = true
//        return button
//    }()
//    
//    // MARK: - Properties
//    private weak var configurator: (any AnyObject & PopupConfigurable)?
//    private var contentViewConstraints: [NSLayoutConstraint] = []
//    
//    // MARK: - Initialization
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        setupBaseUI()
//    }
//    
//    required init?(coder: NSCoder) {
//        fatalError("init(coder:) has not been implemented")
//    }
//    
//    // MARK: - Public Configuration
//    /// 配置弹窗
//    /// - Parameter configurator: 遵守 PopupConfigurable 协议的对象
//    func configure(with configurator: any AnyObject & PopupConfigurable) {
//        self.configurator = configurator
//        
//        // 更新内容
//        configurator.updateContent()
//        
//        // 设置内容视图
//        setupContent(configurator.contentView)
//    }
//    
//    // MARK: - Private Setup
//    private func setupBaseUI() {
//        backgroundColor = .clear
//        
//        addSubview(backgroundView)
//        addSubview(containerView)
//        containerView.addSubview(closeButton)
//        
//        subviews.forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
//        containerView.subviews.forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
//        
//        NSLayoutConstraint.activate([
//            backgroundView.topAnchor.constraint(equalTo: topAnchor),
//            backgroundView.leadingAnchor.constraint(equalTo: leadingAnchor),
//            backgroundView.trailingAnchor.constraint(equalTo: trailingAnchor),
//            backgroundView.bottomAnchor.constraint(equalTo: bottomAnchor),
//            
//            containerView.centerXAnchor.constraint(equalTo: centerXAnchor),
//            containerView.centerYAnchor.constraint(equalTo: centerYAnchor),
//            containerView.widthAnchor.constraint(lessThanOrEqualTo: widthAnchor, constant: -80),
//            containerView.widthAnchor.constraint(greaterThanOrEqualToConstant: 200),
//            
//            closeButton.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 8),
//            closeButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -8),
//            closeButton.widthAnchor.constraint(equalToConstant: 30),
//            closeButton.heightAnchor.constraint(equalToConstant: 30)
//        ])
//    }
//    
//    private func setupContent(_ content: UIView) {
//        // 移除旧的内容视图
//        contentViewConstraints.forEach { $0.isActive = false }
//        containerView.subviews
//            .filter { $0 != closeButton }
//            .forEach { $0.removeFromSuperview() }
//        
//        content.translatesAutoresizingMaskIntoConstraints = false
//        containerView.insertSubview(content, belowSubview: closeButton)
//        
//        contentViewConstraints = [
//            content.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 16),
//            content.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
//            content.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),
//            content.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -16)
//        ]
//        
//        NSLayoutConstraint.activate(contentViewConstraints)
//    }
//    
//    // MARK: - Public Methods
//    func show(in superview: UIView) {
//        superview.addSubview(self)
//        frame = superview.bounds
//        translatesAutoresizingMaskIntoConstraints = false
//        
//        NSLayoutConstraint.activate([
//            topAnchor.constraint(equalTo: superview.topAnchor),
//            leadingAnchor.constraint(equalTo: superview.leadingAnchor),
//            trailingAnchor.constraint(equalTo: superview.trailingAnchor),
//            bottomAnchor.constraint(equalTo: superview.bottomAnchor)
//        ])
//        
//        configurator?.willShow()
//        
//        let duration = configurator?.animationDuration ?? 0.25
//        UIView.animate(withDuration: duration, animations: {
//            self.backgroundView.alpha = 1.0
//            self.containerView.transform = .identity
//        }) { _ in
//            self.configurator?.didShow()
//        }
//    }
//    
//    func hide(reason: PopupDismissReason<Action> = .programmatic) {
//        if let shouldDismiss = configurator?.willDismiss?(reason), !shouldDismiss {
//            print("⚠️ 弹窗关闭被阻止: \(reason.description)")
//            return
//        }
//        
//        let duration = configurator?.animationDuration ?? 0.25
//        UIView.animate(withDuration: duration, animations: {
//            self.backgroundView.alpha = 0
//            self.containerView.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
//        }) { _ in
//            self.removeFromSuperview()
//            self.configurator?.dismissCompletion?(reason)
//        }
//    }
//    
//    // MARK: - Actions
//    @objc private func handleBackgroundTap() {
//        guard let configurator = configurator else { return }
//        if configurator.dismissOnBackgroundTap {
//            hide(reason: .tapBackground)
//        }
//    }
//    
//    @objc private func handleCloseButtonTap() {
//        hide(reason: .tapClose)
//    }
//}
//
//// MARK: - 6. 具体弹窗示例
//
///// 分享弹窗的动作类型
//enum SharePopupAction: String, PopupActionRepresentable {
//    case wechat = "wechat"
//    case moments = "moments"
//    case qq = "qq"
//    case copyLink = "copy"
//    
//    var id: String { rawValue }
//    
//    var title: String {
//        switch self {
//        case .wechat: return "微信"
//        case .moments: return "朋友圈"
//        case .qq: return "QQ"
//        case .copyLink: return "复制链接"
//        }
//    }
//    
//    var icon: UIImage? {
//        let systemName: String
//        switch self {
//        case .wechat: systemName = "message.fill"
//        case .moments: systemName = "person.2.fill"
//        case .qq: systemName = "qq"
//        case .copyLink: systemName = "doc.on.doc"
//        }
//        return UIImage(systemName: systemName)
//    }
//}
//
///// 分享弹窗
//class SharePopupView: BasePopupView<SharePopupAction> {
//    
//    let shareURL: String = ""
//    private let shareTitle: String = ""
//    private let actions: [SharePopupAction] = [.wechat, .moments, .qq, .copyLink]
//    
//    // 自定义回调
//    var onShareCompleted: ((SharePopupAction, Bool) -> Void)?
//    
//    init(shareURL: String, shareTitle: String) {
//        self.shareURL = shareURL
//        self.shareTitle = shareTitle
//        super.init(frame: .zero)
//    }
//    
//    required init?(coder: NSCoder) {
//        fatalError("init(coder:) has not been implemented")
//    }
//    
//    // 实现 PopupConfigurable 协议
//    lazy var contentView: UIView = {
//        let mainStack = UIStackView()
//        mainStack.axis = .vertical
//        mainStack.spacing = 20
//        mainStack.alignment = .fill
//        mainStack.distribution = .fill
//        mainStack.layoutMargins = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
//        mainStack.isLayoutMarginsRelativeArrangement = true
//        
//        // 标题
//        let titleLabel = UILabel()
//        titleLabel.text = "分享到"
//        titleLabel.font = .boldSystemFont(ofSize: 18)
//        titleLabel.textAlignment = .center
//        
//        // 按钮网格
//        let buttonStack = UIStackView()
//        buttonStack.axis = .horizontal
//        buttonStack.spacing = 16
//        buttonStack.distribution = .fillEqually
//        buttonStack.alignment = .fill
//        
//        for action in actions {
//            let button = createActionButton(for: action)
//            buttonStack.addArrangedSubview(button)
//        }
//        
//        // 链接预览
//        let linkPreview = createLinkPreview()
//        
//        mainStack.addArrangedSubview(titleLabel)
//        mainStack.addArrangedSubview(buttonStack)
//        mainStack.addArrangedSubview(linkPreview)
//        
//        return mainStack
//    }()
//    
//    var dismissOnBackgroundTap: Bool { true }
//    var dismissCompletion: ((PopupDismissReason<SharePopupAction>) -> Void)?
//    var willDismiss: ((PopupDismissReason<SharePopupAction>) -> Bool)?
//    
//    private func createActionButton(for action: SharePopupAction) -> UIButton {
//        let button = UIButton(type: .system)
//        
//        var config = UIButton.Configuration.plain()
//        config.image = action.icon
//        config.title = action.title
//        config.imagePadding = 8
//        config.imagePlacement = .top
//        config.baseForegroundColor = .darkText
//        
//        button.configuration = config
//        button.tag = actions.firstIndex(of: action) ?? 0
//        button.addTarget(self, action: #selector(actionButtonTapped(_:)), for: .touchUpInside)
//        
//        return button
//    }
//    
//    private func createLinkPreview() -> UIView {
//        let container = UIView()
//        container.backgroundColor = UIColor.systemGray6
//        container.layer.cornerRadius = 8
//        
//        let stack = UIStackView()
//        stack.axis = .vertical
//        stack.spacing = 4
//        stack.layoutMargins = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
//        stack.isLayoutMarginsRelativeArrangement = true
//        
//        let titleLabel = UILabel()
//        titleLabel.text = shareTitle
//        titleLabel.font = .systemFont(ofSize: 14, weight: .medium)
//        titleLabel.numberOfLines = 1
//        
//        let urlLabel = UILabel()
//        urlLabel.text = shareURL
//        urlLabel.font = .systemFont(ofSize: 12)
//        urlLabel.textColor = .gray
//        urlLabel.numberOfLines = 1
//        
//        stack.addArrangedSubview(titleLabel)
//        stack.addArrangedSubview(urlLabel)
//        
//        container.addSubview(stack)
//        stack.translatesAutoresizingMaskIntoConstraints = false
//        NSLayoutConstraint.activate([
//            stack.topAnchor.constraint(equalTo: container.topAnchor),
//            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
//            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
//            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor)
//        ])
//        
//        return container
//    }
//    
//    @objc private func actionButtonTapped(_ sender: UIButton) {
//        guard sender.tag < actions.count else { return }
//        let action = actions[sender.tag]
//        
//        // 模拟分享操作
//        print("开始分享到: \(action.title)")
//        
//        // 模拟异步分享
//        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
//            // 分享成功
//            self?.hide(reason: .action(action))
//            self?.onShareCompleted?(action, true)
//        }
//    }
//}
//
//// MARK: - 7. 使用示例
//class ViewVController: UIViewController {
//    
//    override func viewDidLoad() {
//        super.viewDidLoad()
//        view.backgroundColor = .white
//    }
//    
//    @IBAction func showSharePopup() {
//        let sharePopup = SharePopupView(
//            shareURL: "https://example.com/product/123",
//            shareTitle: "超值商品限时抢购！"
//        )
//        
//        // 配置弹窗
//        sharePopup.configure(with: sharePopup as! (any PopupConfigurable))
//        
//        // 设置关闭回调
//        sharePopup.dismissCompletion = { reason in
//            switch reason {
//            case .action(let action):
//                switch action {
//                case .wechat:
//                    print("已分享到微信")
//                    self.showToast("分享成功")
//                case .moments:
//                    print("已分享到朋友圈")
//                case .qq:
//                    print("已分享到QQ")
//                case .copyLink:
//                    print("链接已复制")
//                    UIPasteboard.general.string = sharePopup.shareURL
//                }
//                
//            case .tapBackground:
//                print("用户取消了分享")
//                
//            case .tapClose:
//                print("用户点击关闭按钮")
//                
//            case .programmatic:
//                print("代码关闭")
//            }
//        }
//        
//        // 设置自定义回调
//        sharePopup.onShareCompleted = { action, success in
//            print("分享 \(action.title) \(success ? "成功" : "失败")")
//        }
//        
//        sharePopup.show(in: view)
//    }
//    
//    private func showToast(_ message: String) {
//        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
//        present(alert, animated: true)
//        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
//            alert.dismiss(animated: true)
//        }
//    }
//}
