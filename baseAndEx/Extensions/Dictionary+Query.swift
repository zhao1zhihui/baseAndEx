//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import Foundation  // 导入依赖

extension Dictionary where Key == String, Value == String {  // 扩展类型
    var asQueryItems: [URLQueryItem] {  // 定义变量
        map { URLQueryItem(name: $0.key, value: $0.value) }  // 代码块结束
    }  // 代码块结束
}  // 代码块结束
