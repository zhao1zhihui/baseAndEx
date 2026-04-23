//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import Foundation  // 导入依赖

extension Encodable {  // 扩展类型
    // 方法说明：func toJSONData(encoder: JSONEncoder = JSONEncoder()) -> Data?
    func toJSONData(encoder: JSONEncoder = JSONEncoder()) -> Data? {  // 定义函数
        try? encoder.encode(self)  // 异常处理
    }  // 代码块结束

    // 方法说明：func toJSONString(encoder: JSONEncoder = JSONEncoder()) -> String?
    func toJSONString(encoder: JSONEncoder = JSONEncoder()) -> String? {  // 定义函数
        guard let data = try? encoder.encode(self) else { return nil }  // 条件保护
        return String(data: data, encoding: .utf8)  // 返回结果
    }  // 代码块结束
}  // 代码块结束
