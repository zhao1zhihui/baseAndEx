//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import UIKit  // 导入依赖

enum TabBarAppearanceMode {  // 定义枚举
    case system  // 枚举成员
    case custom  // 枚举成员
}  // 代码块结束

class BaseTabBarController: UITabBarController {  // 定义类

    // 方法说明：override func viewDidLoad()
    override func viewDidLoad() {  // 代码块开始
        super.viewDidLoad()  // 说明此行逻辑
        applyTabBarStyle(  // 说明此行逻辑
            backgroundColor: .systemBackground,  // 说明此行逻辑
            tintColor: .label,  // 说明此行逻辑
            unselectedTintColor: .secondaryLabel,  // 说明此行逻辑
            isTranslucent: false,  // 说明此行逻辑
            isTransparent: false,  // 说明此行逻辑
            appearanceMode: .custom  // 说明此行逻辑
        )  // 说明此行逻辑
    }  // 代码块结束

    // 方法说明：func applyTabBarStyle(  // 定义函数
    func applyTabBarStyle(  // 定义函数
        backgroundColor: UIColor,  // 说明此行逻辑
        tintColor: UIColor,  // 说明此行逻辑
        unselectedTintColor: UIColor,  // 说明此行逻辑
        isTranslucent: Bool,  // 说明此行逻辑
        isTransparent: Bool,  // 说明此行逻辑
        appearanceMode: TabBarAppearanceMode = .custom  // 说明此行逻辑
    ) {  // 代码块开始
        tabBar.tintColor = tintColor  // 赋值或初始化
        tabBar.unselectedItemTintColor = unselectedTintColor  // 赋值或初始化

        if #available(iOS 13.0, *) {  // 条件判断
            let appearance = UITabBarAppearance()  // 定义常量
            if appearanceMode == .system {  // 条件判断
                appearance.configureWithDefaultBackground()  // 说明此行逻辑
            } else if isTransparent {  // 条件判断
                appearance.configureWithTransparentBackground()  // 说明此行逻辑
                appearance.backgroundColor = .clear  // 赋值或初始化
                appearance.shadowColor = .clear  // 赋值或初始化
            } else {  // 代码块开始
                appearance.configureWithOpaqueBackground()  // 说明此行逻辑
                appearance.backgroundColor = backgroundColor  // 赋值或初始化
            }  // 代码块结束
            tabBar.standardAppearance = appearance  // 赋值或初始化
            if #available(iOS 15.0, *) {  // 条件判断
                tabBar.scrollEdgeAppearance = appearance  // 赋值或初始化
            }  // 代码块结束
        } else {  // 代码块开始
            tabBar.isTranslucent = isTranslucent  // 赋值或初始化
            if isTransparent {  // 条件判断
                tabBar.backgroundImage = UIImage()  // 赋值或初始化
                tabBar.shadowImage = UIImage()  // 赋值或初始化
                tabBar.barTintColor = .clear  // 赋值或初始化
            } else {  // 代码块开始
                tabBar.backgroundImage = nil  // 赋值或初始化
                tabBar.shadowImage = nil  // 赋值或初始化
                tabBar.barTintColor = backgroundColor  // 赋值或初始化
            }  // 代码块结束
        }  // 代码块结束
    }  // 代码块结束
}  // 代码块结束
