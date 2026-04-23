//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import UIKit  // 导入依赖

final class RouteExampleManualBindViewController: BaseViewController, RouteParamBindable {  // 定义最终类
    private var userId: String = ""  // 赋值或初始化
    private var source: String = ""  // 赋值或初始化

    // 手动绑定参数
    func bind(params: [String : String]) {  // 定义函数
        userId = params["id"] ?? ""  // 赋值或初始化
        source = params["source"] ?? ""  // 赋值或初始化
    }  // 代码块结束

    // 初始化视图
    override func setupViews() {  // 代码块开始
        title = "Route Example - Manual"  // 赋值或初始化
        let label = UILabel()  // 定义常量
        label.textAlignment = .center  // 赋值或初始化
        label.numberOfLines = 0  // 赋值或初始化
        label.text = "id=\(userId)\nsource=\(source)"  // 赋值或初始化
        view.addSubview(label)  // 说明此行逻辑
        label.translatesAutoresizingMaskIntoConstraints = false  // 赋值或初始化
        NSLayoutConstraint.activate([  // 说明此行逻辑
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),  // 说明此行逻辑
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),  // 说明此行逻辑
            label.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 16),  // 说明此行逻辑
            label.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -16)  // 说明此行逻辑
        ])  // 说明此行逻辑
    }  // 代码块结束
}  // 代码块结束
