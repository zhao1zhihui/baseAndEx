//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import UIKit  // 导入依赖

extension UIViewController {  // 扩展类型
    // 方法说明：func topMostViewController() -> UIViewController
    func topMostViewController() -> UIViewController {  // 定义函数
        if let presented = presentedViewController {  // 条件判断
            return presented.topMostViewController()  // 返回结果
        }  // 代码块结束
        if let nav = self as? UINavigationController, let top = nav.topViewController {  // 条件判断
            return top.topMostViewController()  // 返回结果
        }  // 代码块结束
        if let tab = self as? UITabBarController, let selected = tab.selectedViewController {  // 条件判断
            return selected.topMostViewController()  // 返回结果
        }  // 代码块结束
        return self  // 返回结果
    }  // 代码块结束
}  // 代码块结束

extension UIApplication {  // 扩展类型
    var topMostViewController: UIViewController? {  // 定义变量
        guard let windowScene = connectedScenes.compactMap({ $0 as? UIWindowScene }).first,  // 条件保护
              let root = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {  // 定义常量
            return nil  // 返回结果
        }  // 代码块结束
        return root.topMostViewController()  // 返回结果
    }  // 代码块结束
}  // 代码块结束
