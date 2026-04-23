//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import UIKit  // 导入依赖

final class RouteExampleModelBindViewController: BaseViewController, RouteParamModelBindable {  // 定义最终类
    struct Model: Decodable {  // 定义结构体
        let orderId: Int  // 定义常量
        let price: Double  // 定义常量
        let isPaid: Bool  // 定义常量
    }  // 代码块结束

    private var model: Model?  // 说明此行逻辑

    // 绑定解码后的模型
    func bind(model: Model) {  // 定义函数
        self.model = model  // 赋值或初始化
    }  // 代码块结束

    // 初始化视图
    override func setupViews() {  // 代码块开始
        title = "Route Example - Model"  // 赋值或初始化
        let label = UILabel()  // 定义常量
        label.textAlignment = .center  // 赋值或初始化
        label.numberOfLines = 0  // 赋值或初始化
        if let model = model {  // 条件判断
            label.text = "orderId=\(model.orderId)\nprice=\(model.price)\nisPaid=\(model.isPaid)"  // 赋值或初始化
        } else {  // 代码块开始
            label.text = "model is nil"  // 赋值或初始化
        }  // 代码块结束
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
