//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import UIKit  // 导入依赖

extension UIView {  // 扩展类型
    @discardableResult  // 说明此行逻辑
    // 方法说明：func pinEdges(to other: UIView, insets: UIEdgeInsets = .zero) -> [NSLayoutConstraint]
    func pinEdges(to other: UIView, insets: UIEdgeInsets = .zero) -> [NSLayoutConstraint] {  // 定义函数
        translatesAutoresizingMaskIntoConstraints = false  // 赋值或初始化
        let constraints = [  // 定义常量
            topAnchor.constraint(equalTo: other.topAnchor, constant: insets.top),  // 说明此行逻辑
            leadingAnchor.constraint(equalTo: other.leadingAnchor, constant: insets.left),  // 说明此行逻辑
            trailingAnchor.constraint(equalTo: other.trailingAnchor, constant: -insets.right),  // 说明此行逻辑
            bottomAnchor.constraint(equalTo: other.bottomAnchor, constant: -insets.bottom)  // 说明此行逻辑
        ]  // 说明此行逻辑
        NSLayoutConstraint.activate(constraints)  // 说明此行逻辑
        return constraints  // 返回结果
    }  // 代码块结束
}  // 代码块结束
