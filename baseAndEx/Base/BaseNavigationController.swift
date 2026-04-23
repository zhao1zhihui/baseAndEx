//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import UIKit  // 导入依赖

class BaseNavigationController: UINavigationController, UIGestureRecognizerDelegate {  // 定义类

    // 方法说明：override func viewDidLoad()
    override func viewDidLoad() {  // 代码块开始
        super.viewDidLoad()  // 说明此行逻辑
        configureInteractivePop()  // 说明此行逻辑
        apply(style: .default, animated: false)  // 说明此行逻辑
    }  // 代码块结束

    private func configureInteractivePop() {  // 代码块开始
        interactivePopGestureRecognizer?.delegate = self  // 赋值或初始化
        interactivePopGestureRecognizer?.isEnabled = true  // 赋值或初始化
    }  // 代码块结束

    // 方法说明：func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {  // 定义函数
        return viewControllers.count > 1  // 返回结果
    }  // 代码块结束

    // 方法说明：func apply(style: NavigationBarStyle, animated: Bool)
    func apply(style: NavigationBarStyle, animated: Bool) {  // 定义函数
        setNavigationBarHidden(style.isHidden, animated: animated)  // 说明此行逻辑
        navigationBar.prefersLargeTitles = style.prefersLargeTitles  // 赋值或初始化

        if #available(iOS 13.0, *) {  // 条件判断
            let appearance = UINavigationBarAppearance()  // 定义常量
            if style.appearanceMode == .system {  // 条件判断
                appearance.configureWithDefaultBackground()  // 说明此行逻辑
            } else if style.isTransparent {  // 条件判断
                appearance.configureWithTransparentBackground()  // 说明此行逻辑
                appearance.backgroundColor = .clear  // 赋值或初始化
                appearance.shadowColor = style.shadowColor ?? .clear  // 赋值或初始化
            } else {  // 代码块开始
                appearance.configureWithOpaqueBackground()  // 说明此行逻辑
                appearance.backgroundColor = style.backgroundColor  // 赋值或初始化
                appearance.shadowColor = style.shadowColor  // 赋值或初始化
            }  // 代码块结束

            appearance.titleTextAttributes = [.foregroundColor: style.titleColor]  // 赋值或初始化
            appearance.largeTitleTextAttributes = [.foregroundColor: style.titleColor]  // 赋值或初始化

            navigationBar.standardAppearance = appearance  // 赋值或初始化
            navigationBar.scrollEdgeAppearance = appearance  // 赋值或初始化
            navigationBar.compactAppearance = appearance  // 赋值或初始化
            if #available(iOS 15.0, *) {  // 条件判断
                navigationBar.compactScrollEdgeAppearance = appearance  // 赋值或初始化
            }  // 代码块结束
        } else {  // 代码块开始
            if style.isTransparent {  // 条件判断
                navigationBar.setBackgroundImage(UIImage(), for: .default)  // 说明此行逻辑
                navigationBar.shadowImage = UIImage()  // 赋值或初始化
                navigationBar.isTranslucent = true  // 赋值或初始化
            } else {  // 代码块开始
                navigationBar.setBackgroundImage(nil, for: .default)  // 说明此行逻辑
                navigationBar.shadowImage = nil  // 赋值或初始化
                navigationBar.barTintColor = style.backgroundColor  // 赋值或初始化
                navigationBar.isTranslucent = false  // 赋值或初始化
            }  // 代码块结束
            navigationBar.titleTextAttributes = [.foregroundColor: style.titleColor]  // 赋值或初始化
        }  // 代码块结束

        navigationBar.tintColor = style.tintColor  // 赋值或初始化
    }  // 代码块结束
}  // 代码块结束
