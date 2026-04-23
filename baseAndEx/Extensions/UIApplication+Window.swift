//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import UIKit  // 导入依赖

extension UIApplication {  // 扩展类型
    static var activeWindowScene: UIWindowScene? {  // 代码块开始
        shared.connectedScenes  // 说明此行逻辑
            .compactMap { $0 as? UIWindowScene }  // 代码块结束
            .first { $0.activationState == .foregroundActive }  // 代码块结束
    }  // 代码块结束

    static var keyWindow: UIWindow? {  // 代码块开始
        activeWindowScene?.windows.first { $0.isKeyWindow }  // 代码块结束
    }  // 代码块结束

    static var rootViewController: UIViewController? {  // 代码块开始
        keyWindow?.rootViewController  // 说明此行逻辑
    }  // 代码块结束

    static var topViewController: UIViewController? {  // 代码块开始
        rootViewController?.topMostViewController()  // 说明此行逻辑
    }  // 代码块结束
}  // 代码块结束

extension UIViewController {  // 扩展类型
    var topSafeAreaInset: CGFloat {  // 定义变量
        view.safeAreaInsets.top  // 说明此行逻辑
    }  // 代码块结束

    var bottomSafeAreaInset: CGFloat {  // 定义变量
        view.safeAreaInsets.bottom  // 说明此行逻辑
    }  // 代码块结束

    var navigationBarHeight: CGFloat {  // 定义变量
        navigationController?.navigationBar.frame.height ?? 0  // 说明此行逻辑
    }  // 代码块结束

    var tabBarHeight: CGFloat {  // 定义变量
        tabBarController?.tabBar.frame.height ?? 0  // 说明此行逻辑
    }  // 代码块结束
}  // 代码块结束

extension UIScreen {  // 扩展类型
    static var width: CGFloat { main.bounds.width }  // 代码块结束
    static var height: CGFloat { main.bounds.height }  // 代码块结束
    static var size: CGSize { main.bounds.size }  // 代码块结束
}  // 代码块结束
