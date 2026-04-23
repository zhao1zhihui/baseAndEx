//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import UIKit  // 导入依赖

class ViewController: BaseViewController {  // 定义类

    private let stack = UIStackView()  // 赋值或初始化
    private let nativeButton = UIButton(type: .system)  // 赋值或初始化
    private let exampleHubButton = UIButton(type: .system)  // 赋值或初始化
    private let webButton = UIButton(type: .system)  // 赋值或初始化
    private let safariButton = UIButton(type: .system)  // 赋值或初始化
    private let appButton = UIButton(type: .system)  // 赋值或初始化

    override func viewDidLoad() {  // 代码块开始
        super.viewDidLoad()  // 说明此行逻辑
        title = "Home"  // 赋值或初始化
        
        let cameraPermission = CameraPermission()
        let locationPermission = LocationPermission()
        let notificationPermission = NotificationPermission()
        
        PermissionQueueManager.shared.request([
            (permission: cameraPermission, completion: { result in
                switch result {
                case .success(let type):
                    print("相机成功: \(type)")
                case .failure(let error):
                    print("相机失败: \(error)")
                }
            }),
            (permission: locationPermission, completion: { result in
                switch result {
                case .success(let type):
                    print("位置成功: \(type)")
                case .failure(let error):
                    print("位置失败: \(error)")
                }
            }),
            (permission: notificationPermission, completion: { result in
                switch result {
                case .success(let type):
                    print("通知成功: \(type)")
                case .failure(let error):
                    print("通知失败: \(error)")
                }
            })
        ]) {
            print("所有权限处理完成")
        }
    }  // 代码块结束

    override func preferredNavigationBarStyle() -> NavigationBarStyle {  // 函数签名或返回类型
        .custom(backgroundColor: .systemBackground, titleColor: .label, tintColor: .label)  // 说明此行逻辑
    }  // 代码块结束

    override func setupViews() {  // 代码块开始
        // 初始化按钮与布局
        stack.axis = .vertical  // 赋值或初始化
        stack.spacing = 12  // 赋值或初始化
        stack.alignment = .fill  // 赋值或初始化

        nativeButton.setTitle("Native: user/42", for: .normal)  // 说明此行逻辑
        exampleHubButton.setTitle("Route Example Hub", for: .normal)  // 说明此行逻辑
        webButton.setTitle("Web (In-App Safari)", for: .normal)  // 说明此行逻辑
        safariButton.setTitle("Open Safari", for: .normal)  // 说明此行逻辑
        appButton.setTitle("Open Other App", for: .normal)  // 说明此行逻辑

        nativeButton.addTarget(self, action: #selector(openNative), for: .touchUpInside)  // 说明此行逻辑
        exampleHubButton.addTarget(self, action: #selector(openExampleHub), for: .touchUpInside)  // 说明此行逻辑
        webButton.addTarget(self, action: #selector(openWeb), for: .touchUpInside)  // 说明此行逻辑
        safariButton.addTarget(self, action: #selector(openSafari), for: .touchUpInside)  // 说明此行逻辑
        appButton.addTarget(self, action: #selector(openOtherApp), for: .touchUpInside)  // 说明此行逻辑

        [nativeButton, exampleHubButton, webButton, safariButton, appButton].forEach { stack.addArrangedSubview($0) }  // 代码块结束
        view.addSubview(stack)  // 说明此行逻辑
    }  // 代码块结束

    override func setupConstraints() {  // 代码块开始
        // 布局约束
        stack.translatesAutoresizingMaskIntoConstraints = false  // 赋值或初始化
        NSLayoutConstraint.activate([  // 说明此行逻辑
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),  // 说明此行逻辑
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),  // 说明此行逻辑
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor)  // 说明此行逻辑
        ])  // 说明此行逻辑
    }  // 代码块结束

    @objc private func openNative() {  // 代码块开始
        // 原生页面示例
        _ = JoyRouter.shared.open(urlString: "joycredit://native?page=userDetail&id=42")
    }  // 代码块结束

    @objc private func openExampleHub() {  // 代码块开始
        // 路由示例聚合页
        _ = JoyRouter.shared.open(urlString: "joycredit://native?page=exampleHub")
    }  // 代码块结束

    @objc private func openWeb() {  // 代码块开始
        // WebView 示例
        _ = JoyRouter.shared.open(urlString: "joycredit://webView?url=https://apple.com&fullStyle=true")
    }  // 代码块结束

    @objc private func openSafari() {  // 代码块开始
        // Safari 示例
        _ = JoyRouter.shared.open(urlString: "joycredit://safari?url=https://developer.apple.com")
    }  // 代码块结束

    @objc private func openOtherApp() {  // 代码块开始
// 说明此行逻辑
        // 外部 App 示例
        _ = JoyRouter.shared.open(urlString: "joycredit://app?url=weixin://")
    }  // 代码块结束

}  // 代码块结束
