//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import UIKit  // 导入依赖

class BaseViewController: UIViewController {  // 定义类
    typealias BarButtonHandler = () -> Void  // 函数签名或返回类型
    private var leftHandlers: [BarButtonHandler?] = []  // 赋值或初始化
    private var rightHandlers: [BarButtonHandler?] = []  // 赋值或初始化

    // 方法说明：override func viewDidLoad()
    override func viewDidLoad() {  // 代码块开始
        super.viewDidLoad()  // 说明此行逻辑
        view.backgroundColor = .systemBackground  // 赋值或初始化
        setupViews()  // 说明此行逻辑
        setupConstraints()  // 说明此行逻辑
        bindViewModel()  // 说明此行逻辑
    }  // 代码块结束

    // 方法说明：override func viewWillAppear(_ animated: Bool)
    override func viewWillAppear(_ animated: Bool) {  // 代码块开始
        super.viewWillAppear(animated)  // 说明此行逻辑
        applyNavigationBarStyle(animated: animated)  // 说明此行逻辑
    }  // 代码块结束

// 说明此行逻辑

    // 方法说明：func preferredNavigationBarStyle() -> NavigationBarStyle
    func preferredNavigationBarStyle() -> NavigationBarStyle {  // 定义函数
        .default  // 说明此行逻辑
    }  // 代码块结束

    // 方法说明：func applyNavigationBarStyle(animated: Bool)
    func applyNavigationBarStyle(animated: Bool) {  // 定义函数
        if let nav = navigationController as? BaseNavigationController {  // 条件判断
            nav.apply(style: preferredNavigationBarStyle(), animated: animated)  // 说明此行逻辑
        } else if let nav = navigationController {  // 赋值或初始化
// 赋值或初始化
            nav.setNavigationBarHidden(preferredNavigationBarStyle().isHidden, animated: animated)  // 说明此行逻辑
        }  // 代码块结束
    }  // 代码块结束

// 说明此行逻辑

    @discardableResult  // 说明此行逻辑
    // 方法说明：func setLeftBarButton(title: String, handler: BarButtonHandler? = nil) -> UIBarButtonItem
    func setLeftBarButton(title: String, handler: BarButtonHandler? = nil) -> UIBarButtonItem {  // 定义函数
        return setLeftBarButtons(titles: [title], handlers: [handler]).first!  // 返回结果
    }  // 代码块结束

    @discardableResult  // 说明此行逻辑
    // 方法说明：func setLeftBarButton(image: UIImage, handler: BarButtonHandler? = nil) -> UIBarButtonItem
    func setLeftBarButton(image: UIImage, handler: BarButtonHandler? = nil) -> UIBarButtonItem {  // 定义函数
        return setLeftBarButtons(images: [image], handlers: [handler]).first!  // 返回结果
    }  // 代码块结束

    @discardableResult  // 说明此行逻辑
    // 方法说明：func setLeftBarButton(customView: UIView, handler: BarButtonHandler? = nil) -> UIBarButtonItem
    func setLeftBarButton(customView: UIView, handler: BarButtonHandler? = nil) -> UIBarButtonItem {  // 定义函数
        return setLeftBarButtons(customViews: [customView], handlers: [handler]).first!  // 返回结果
    }  // 代码块结束

    @discardableResult  // 说明此行逻辑
    // 方法说明：func setRightBarButton(title: String, handler: BarButtonHandler? = nil) -> UIBarButtonItem
    func setRightBarButton(title: String, handler: BarButtonHandler? = nil) -> UIBarButtonItem {  // 定义函数
        return setRightBarButtons(titles: [title], handlers: [handler]).first!  // 返回结果
    }  // 代码块结束

    @discardableResult  // 说明此行逻辑
    // 方法说明：func setRightBarButton(image: UIImage, handler: BarButtonHandler? = nil) -> UIBarButtonItem
    func setRightBarButton(image: UIImage, handler: BarButtonHandler? = nil) -> UIBarButtonItem {  // 定义函数
        return setRightBarButtons(images: [image], handlers: [handler]).first!  // 返回结果
    }  // 代码块结束

    @discardableResult  // 说明此行逻辑
    // 方法说明：func setRightBarButton(customView: UIView, handler: BarButtonHandler? = nil) -> UIBarButtonItem
    func setRightBarButton(customView: UIView, handler: BarButtonHandler? = nil) -> UIBarButtonItem {  // 定义函数
        return setRightBarButtons(customViews: [customView], handlers: [handler]).first!  // 返回结果
    }  // 代码块结束

    // 方法说明：func setRightBarButtons(_ items: [UIBarButtonItem])
    func setRightBarButtons(_ items: [UIBarButtonItem]) {  // 定义函数
        navigationItem.rightBarButtonItems = items  // 赋值或初始化
    }  // 代码块结束

    @discardableResult  // 说明此行逻辑
    // 方法说明：func setLeftBarButtons(titles: [String], handlers: [BarButtonHandler?] = []) -> [UIBarButtonItem]
    func setLeftBarButtons(titles: [String], handlers: [BarButtonHandler?] = []) -> [UIBarButtonItem] {  // 定义函数
        let items = titles.enumerated().map { index, title in  // 定义常量
            let item = UIBarButtonItem(title: title, style: .plain, target: self, action: #selector(didTapLeftBarButton(_:)))  // 定义常量
            item.tag = index  // 赋值或初始化
            return item  // 返回结果
        }  // 代码块结束
        leftHandlers = normalizedHandlers(handlers, count: items.count)  // 赋值或初始化
        navigationItem.leftBarButtonItems = items  // 赋值或初始化
        return items  // 返回结果
    }  // 代码块结束

    @discardableResult  // 说明此行逻辑
    // 方法说明：func setLeftBarButtons(images: [UIImage], handlers: [BarButtonHandler?] = []) -> [UIBarButtonItem]
    func setLeftBarButtons(images: [UIImage], handlers: [BarButtonHandler?] = []) -> [UIBarButtonItem] {  // 定义函数
        let items = images.enumerated().map { index, image in  // 定义常量
            let item = UIBarButtonItem(image: image, style: .plain, target: self, action: #selector(didTapLeftBarButton(_:)))  // 定义常量
            item.tag = index  // 赋值或初始化
            return item  // 返回结果
        }  // 代码块结束
        leftHandlers = normalizedHandlers(handlers, count: items.count)  // 赋值或初始化
        navigationItem.leftBarButtonItems = items  // 赋值或初始化
        return items  // 返回结果
    }  // 代码块结束

    @discardableResult  // 说明此行逻辑
    // 方法说明：func setLeftBarButtons(customViews: [UIView], handlers: [BarButtonHandler?] = []) -> [UIBarButtonItem]
    func setLeftBarButtons(customViews: [UIView], handlers: [BarButtonHandler?] = []) -> [UIBarButtonItem] {  // 定义函数
        let items = customViews.enumerated().map { index, view in  // 定义常量
            attachTap(to: view, index: index, side: .left)  // 说明此行逻辑
            let item = UIBarButtonItem(customView: view)  // 定义常量
            item.tag = index  // 赋值或初始化
            return item  // 返回结果
        }  // 代码块结束
        leftHandlers = normalizedHandlers(handlers, count: items.count)  // 赋值或初始化
        navigationItem.leftBarButtonItems = items  // 赋值或初始化
        return items  // 返回结果
    }  // 代码块结束

    @discardableResult  // 说明此行逻辑
    // 方法说明：func setRightBarButtons(titles: [String], handlers: [BarButtonHandler?] = []) -> [UIBarButtonItem]
    func setRightBarButtons(titles: [String], handlers: [BarButtonHandler?] = []) -> [UIBarButtonItem] {  // 定义函数
        let items = titles.enumerated().map { index, title in  // 定义常量
            let item = UIBarButtonItem(title: title, style: .plain, target: self, action: #selector(didTapRightBarButton(_:)))  // 定义常量
            item.tag = index  // 赋值或初始化
            return item  // 返回结果
        }  // 代码块结束
        rightHandlers = normalizedHandlers(handlers, count: items.count)  // 赋值或初始化
        navigationItem.rightBarButtonItems = items  // 赋值或初始化
        return items  // 返回结果
    }  // 代码块结束

    @discardableResult  // 说明此行逻辑
    // 方法说明：func setRightBarButtons(images: [UIImage], handlers: [BarButtonHandler?] = []) -> [UIBarButtonItem]
    func setRightBarButtons(images: [UIImage], handlers: [BarButtonHandler?] = []) -> [UIBarButtonItem] {  // 定义函数
        let items = images.enumerated().map { index, image in  // 定义常量
            let item = UIBarButtonItem(image: image, style: .plain, target: self, action: #selector(didTapRightBarButton(_:)))  // 定义常量
            item.tag = index  // 赋值或初始化
            return item  // 返回结果
        }  // 代码块结束
        rightHandlers = normalizedHandlers(handlers, count: items.count)  // 赋值或初始化
        navigationItem.rightBarButtonItems = items  // 赋值或初始化
        return items  // 返回结果
    }  // 代码块结束

    @discardableResult  // 说明此行逻辑
    // 方法说明：func setRightBarButtons(customViews: [UIView], handlers: [BarButtonHandler?] = []) -> [UIBarButtonItem]
    func setRightBarButtons(customViews: [UIView], handlers: [BarButtonHandler?] = []) -> [UIBarButtonItem] {  // 定义函数
        let items = customViews.enumerated().map { index, view in  // 定义常量
            attachTap(to: view, index: index, side: .right)  // 说明此行逻辑
            let item = UIBarButtonItem(customView: view)  // 定义常量
            item.tag = index  // 赋值或初始化
            return item  // 返回结果
        }  // 代码块结束
        rightHandlers = normalizedHandlers(handlers, count: items.count)  // 赋值或初始化
        navigationItem.rightBarButtonItems = items  // 赋值或初始化
        return items  // 返回结果
    }  // 代码块结束

    @objc private func didTapLeftBarButton(_ sender: UIBarButtonItem) {  // 代码块开始
        let index = sender.tag  // 定义常量
        if index >= 0 && index < leftHandlers.count {  // 条件判断
            leftHandlers[index]?()  // 说明此行逻辑
        }  // 代码块结束
    }  // 代码块结束

    @objc private func didTapRightBarButton(_ sender: UIBarButtonItem) {  // 代码块开始
        let index = sender.tag  // 定义常量
        if index >= 0 && index < rightHandlers.count {  // 条件判断
            rightHandlers[index]?()  // 说明此行逻辑
        }  // 代码块结束
    }  // 代码块结束

    @objc private func didTapCustomLeft(_ sender: UITapGestureRecognizer) {  // 代码块开始
        guard let view = sender.view else { return }  // 条件保护
        let index = view.tag  // 定义常量
        if index >= 0 && index < leftHandlers.count {  // 条件判断
            leftHandlers[index]?()  // 说明此行逻辑
        }  // 代码块结束
    }  // 代码块结束

    @objc private func didTapCustomRight(_ sender: UITapGestureRecognizer) {  // 代码块开始
        guard let view = sender.view else { return }  // 条件保护
        let index = view.tag  // 定义常量
        if index >= 0 && index < rightHandlers.count {  // 条件判断
            rightHandlers[index]?()  // 说明此行逻辑
        }  // 代码块结束
    }  // 代码块结束

    private enum BarSide { case left, right }  // 代码块结束

    private func attachTap(to view: UIView, index: Int, side: BarSide) {  // 代码块开始
        view.isUserInteractionEnabled = true  // 赋值或初始化
        view.tag = index  // 赋值或初始化
        if let control = view as? UIControl {  // 条件判断
            let action = side == .left ? #selector(didTapCustomLeft(_:)) : #selector(didTapCustomRight(_:))  // 定义常量
            control.addTarget(self, action: action, for: .touchUpInside)  // 说明此行逻辑
        } else {  // 代码块开始
            let action = side == .left ? #selector(didTapCustomLeft(_:)) : #selector(didTapCustomRight(_:))  // 定义常量
            let tap = UITapGestureRecognizer(target: self, action: action)  // 定义常量
            view.addGestureRecognizer(tap)  // 说明此行逻辑
        }  // 代码块结束
    }  // 代码块结束

    private func normalizedHandlers(_ handlers: [BarButtonHandler?], count: Int) -> [BarButtonHandler?] {  // 函数签名或返回类型
        if handlers.count >= count { return Array(handlers.prefix(count)) }  // 条件判断
        return handlers + Array(repeating: nil, count: max(0, count - handlers.count))  // 返回结果
    }  // 代码块结束

// 说明此行逻辑

    // 方法说明：func setupViews()
    func setupViews() {  // 定义函数
// 定义函数
    }  // 代码块结束

    // 方法说明：func setupConstraints()
    func setupConstraints() {  // 定义函数
// 定义函数
    }  // 代码块结束

    // 方法说明：func bindViewModel()
    func bindViewModel() {  // 定义函数
// 定义函数
    }  // 代码块结束
}  // 代码块结束
