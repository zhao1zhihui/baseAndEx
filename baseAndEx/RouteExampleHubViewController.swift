//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import UIKit  // 导入依赖

final class RouteExampleHubViewController: BaseTableViewController {  // 定义最终类
    private struct Section {  // 代码块开始
        let title: String  // 定义常量
        let items: [RouteExampleItem]  // 定义常量
    }  // 代码块结束

    private struct RouteExampleItem {  // 代码块开始
        let title: String  // 定义常量
        let url: String  // 定义常量
    }  // 代码块结束

    private let sections: [Section] = [  // 赋值或初始化
        Section(title: "Param Bind", items: [  // 说明此行逻辑
            RouteExampleItem(title: "Manual Bind Example", url: "joycredit://native?page=exampleManualBind&id=888&source=hub"),
            RouteExampleItem(title: "Model Bind Example", url: "joycredit://native?page=exampleModelBind&orderId=9001&price=199.9&isPaid=true")
        ]),  // 说明此行逻辑
        Section(title: "Web", items: [  // 说明此行逻辑
            RouteExampleItem(title: "Custom WebView", url: "joycredit://webView?url=https://apple.com&fullStyle=true"),
            RouteExampleItem(title: "Safari", url: "joycredit://safari?url=https://developer.apple.com")
        ]),  // 说明此行逻辑
        Section(title: "External", items: [  // 说明此行逻辑
            RouteExampleItem(title: "Other App (WeChat)", url: "joycredit://app?url=weixin://")
        ])  // 说明此行逻辑
    ]  // 说明此行逻辑

    // 初始化视图
    override func setupViews() {  // 代码块开始
        title = "Route Examples"  // 赋值或初始化
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")  // 说明此行逻辑
    }  // 代码块结束

    // 分区数量
    override func numberOfSections(in tableView: UITableView) -> Int {  // 函数签名或返回类型
        sections.count  // 说明此行逻辑
    }  // 代码块结束

    // 行数
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {  // 函数签名或返回类型
        sections[section].items.count  // 说明此行逻辑
    }  // 代码块结束

    // 分区标题
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {  // 函数签名或返回类型
        sections[section].title  // 说明此行逻辑
    }  // 代码块结束

    // 单元格配置
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {  // 函数签名或返回类型
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)  // 定义常量
        cell.accessoryType = .disclosureIndicator  // 赋值或初始化
        cell.textLabel?.text = sections[indexPath.section].items[indexPath.row].title  // 赋值或初始化
        return cell  // 返回结果
    }  // 代码块结束

    // 点击跳转
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {  // 代码块开始
        tableView.deselectRow(at: indexPath, animated: true)  // 说明此行逻辑
        let item = sections[indexPath.section].items[indexPath.row]  // 定义常量
        _ = JoyRouter.shared.open(urlString: item.url)  // 赋值或初始化
    }  // 代码块结束
}  // 代码块结束
