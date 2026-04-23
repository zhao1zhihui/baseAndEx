//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import UIKit  // 导入依赖

extension UIColor {  // 扩展类型
// 扩展类型
// 扩展类型
    static func fromHex(_ hex: String, default defaultColor: UIColor = .clear) -> UIColor {  // 函数签名或返回类型
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)  // 定义常量
        let hexString = cleaned.hasPrefix("#") ? String(cleaned.dropFirst()) : cleaned  // 定义常量
        let length = hexString.count  // 定义常量

        guard [3, 4, 6, 8].contains(length), let value = Int(hexString, radix: 16) else {  // 条件保护
            return defaultColor  // 返回结果
        }  // 代码块结束

        let r, g, b, a: CGFloat  // 定义常量

        switch length {  // 分支判断
        case 3: // RGB
            r = CGFloat((value >> 8) & 0xF) / 15.0  // 赋值或初始化
            g = CGFloat((value >> 4) & 0xF) / 15.0  // 赋值或初始化
            b = CGFloat(value & 0xF) / 15.0  // 赋值或初始化
            a = 1.0  // 赋值或初始化
        case 4: // RGBA
            r = CGFloat((value >> 12) & 0xF) / 15.0  // 赋值或初始化
            g = CGFloat((value >> 8) & 0xF) / 15.0  // 赋值或初始化
            b = CGFloat((value >> 4) & 0xF) / 15.0  // 赋值或初始化
            a = CGFloat(value & 0xF) / 15.0  // 赋值或初始化
        case 6: // RRGGBB
            r = CGFloat((value >> 16) & 0xFF) / 255.0  // 赋值或初始化
            g = CGFloat((value >> 8) & 0xFF) / 255.0  // 赋值或初始化
            b = CGFloat(value & 0xFF) / 255.0  // 赋值或初始化
            a = 1.0  // 赋值或初始化
        default: // 8 => RRGGBBAA
            r = CGFloat((value >> 24) & 0xFF) / 255.0  // 赋值或初始化
            g = CGFloat((value >> 16) & 0xFF) / 255.0  // 赋值或初始化
            b = CGFloat((value >> 8) & 0xFF) / 255.0  // 赋值或初始化
            a = CGFloat(value & 0xFF) / 255.0  // 赋值或初始化
        }  // 代码块结束

        return UIColor(red: r, green: g, blue: b, alpha: a)  // 返回结果
    }  // 代码块结束
}  // 代码块结束
