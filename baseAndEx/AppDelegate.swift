//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import UIKit  // 导入依赖

@main  // 说明此行逻辑
class AppDelegate: UIResponder, UIApplicationDelegate {  // 定义类



    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {  // 定义函数
// 定义函数
        JoyRouter.shared.config.appSchemes = ["joycredit", "baseandex"]  // 赋值或初始化
        return true  // 返回结果
    }  // 代码块结束

// 说明此行逻辑

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {  // 定义函数
// 定义函数
// 定义函数
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)  // 返回结果
    }  // 代码块结束

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {  // 定义函数
// 定义函数
// 定义函数
// 定义函数
    }  // 代码块结束


}  // 代码块结束
