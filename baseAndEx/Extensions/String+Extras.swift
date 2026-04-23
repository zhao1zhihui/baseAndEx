//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import Foundation  // 导入依赖

extension String {  // 扩展类型
    var trimmed: String {  // 定义变量
        trimmingCharacters(in: .whitespacesAndNewlines)  // 说明此行逻辑
    }  // 代码块结束

    var asURL: URL? {  // 定义变量
        URL(string: self)  // 说明此行逻辑
    }  // 代码块结束

    var urlQueryDecoding: String? {  // 定义变量
        removingPercentEncoding  // 说明此行逻辑
    }  // 代码块结束
}  // 代码块结束
