//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import Foundation  // 导入依赖

extension URL {  // 扩展类型
    var queryParameters: [String: String]? {  // 定义变量
        guard let components = URLComponents(url: self, resolvingAgainstBaseURL: false),  // 条件保护
              let items = components.queryItems else { return nil }  // 定义常量
        var result: [String: String] = [:]  // 定义变量
        for item in items {  // 循环遍历
            if let value = item.value {  // 条件判断
                result[item.name] = value  // 赋值或初始化
            }  // 代码块结束
        }  // 代码块结束
        return result.isEmpty ? nil : result  // 返回结果
    }  // 代码块结束
}  // 代码块结束
