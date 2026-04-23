//
//  SafeCodable.swift
//  baseAndEx
//
//  提供安全的 Codable 解码：
//  - 字段缺失时使用默认值
//  - 类型不匹配时降级为默认值或尽量转换
//

import Foundation

// MARK: - 默认值协议
protocol DefaultValue {
    associatedtype Value: Decodable
    static var defaultValue: Value { get }
}

// 常用默认值
enum DefaultEmptyString: DefaultValue { static let defaultValue = "" }
enum DefaultZeroInt: DefaultValue { static let defaultValue = 0 }
enum DefaultZeroDouble: DefaultValue { static let defaultValue = 0.0 }
enum DefaultFalse: DefaultValue { static let defaultValue = false }

// MARK: - 默认值包装器（字段缺失或类型不匹配时使用默认值）
@propertyWrapper
struct Default<T: DefaultValue>: Decodable {
    var wrappedValue: T.Value

    init() {
        wrappedValue = T.defaultValue
    }

    init(from decoder: Decoder) throws {
        let container = try? decoder.singleValueContainer()
        if let value = try? container?.decode(T.Value.self) {
            wrappedValue = value
        } else {
            wrappedValue = T.defaultValue
        }
    }
}

// MARK: - 忽略解码包装器
// 用于不需要从后端解码的字段，保持默认值
@propertyWrapper
struct IgnoreDecode<T: DefaultValue>: Decodable {
    var wrappedValue: T.Value

    init() {
        self.wrappedValue = T.defaultValue
    }

    init(from decoder: Decoder) throws {
        // 完全忽略解码，始终保持默认值
        self.wrappedValue = T.defaultValue
    }
}

// MARK: - 容错字符串
@propertyWrapper
struct LossyString: Decodable {
    var wrappedValue: String

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(String.self) {
            wrappedValue = value
        } else if let value = try? container.decode(Int.self) {
            wrappedValue = String(value)
        } else if let value = try? container.decode(Double.self) {
            wrappedValue = String(value)
        } else if let value = try? container.decode(Bool.self) {
            wrappedValue = String(value)
        } else {
            wrappedValue = ""
        }
    }
}

// MARK: - 容错 Int
@propertyWrapper
struct LossyInt: Decodable {
    var wrappedValue: Int

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(Int.self) {
            wrappedValue = value
        } else if let value = try? container.decode(String.self), let v = Int(value) {
            wrappedValue = v
        } else if let value = try? container.decode(Double.self) {
            wrappedValue = Int(value)
        } else if let value = try? container.decode(Bool.self) {
            wrappedValue = value ? 1 : 0
        } else {
            wrappedValue = 0
        }
    }
}

// MARK: - 容错 Double
@propertyWrapper
struct LossyDouble: Decodable {
    var wrappedValue: Double

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(Double.self) {
            wrappedValue = value
        } else if let value = try? container.decode(String.self), let v = Double(value) {
            wrappedValue = v
        } else if let value = try? container.decode(Int.self) {
            wrappedValue = Double(value)
        } else if let value = try? container.decode(Bool.self) {
            wrappedValue = value ? 1.0 : 0.0
        } else {
            wrappedValue = 0.0
        }
    }
}

// MARK: - 容错 Bool
@propertyWrapper
struct LossyBool: Decodable {
    var wrappedValue: Bool

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(Bool.self) {
            wrappedValue = value
        } else if let value = try? container.decode(String.self) {
            switch value.lowercased() {
            case "1", "true", "yes": wrappedValue = true
            case "0", "false", "no": wrappedValue = false
            default: wrappedValue = false
            }
        } else if let value = try? container.decode(Int.self) {
            wrappedValue = value != 0
        } else if let value = try? container.decode(Double.self) {
            wrappedValue = value != 0
        } else {
            wrappedValue = false
        }
    }
}

// MARK: - 容错数组（跳过无法解析的元素）
@propertyWrapper
struct LossyArray<Element: Decodable>: Decodable {
    var wrappedValue: [Element]

    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        var result: [Element] = []
        while !container.isAtEnd {
            if let value = try? container.decode(Element.self) {
                result.append(value)
            } else {
                _ = try? container.decode(EmptyDecodable.self)
            }
        }
        wrappedValue = result
    }
}

// 用于跳过无法解析的元素
private struct EmptyDecodable: Decodable {}

// MARK: - 安全解码入口
enum SafeDecoding {
    // 从 Data 安全解码
    static func decode<T: Decodable>(_ type: T.Type, from data: Data) -> T? {
        let decoder = JSONDecoder()
        return try? decoder.decode(T.self, from: data)
    }

    // 从参数字典安全解码
    static func decodeFromParams<T: Decodable>(_ type: T.Type, params: [String: String]) -> T? {
        let converted = params.mapValues { normalizeValue($0) }
        guard JSONSerialization.isValidJSONObject(converted),
              let data = try? JSONSerialization.data(withJSONObject: converted, options: []) else {
            return nil
        }
        return decode(T.self, from: data)
    }

    // 将字符串归一化为 Bool/Int/Double/String
    private static func normalizeValue(_ value: String) -> Any {
        let lower = value.lowercased()
        if lower == "true" || lower == "false" {
            return lower == "true"
        }
        if let intValue = Int(value) {
            return intValue
        }
        if let doubleValue = Double(value) {
            return doubleValue
        }
        return value
    }

    // 已移除全局归一化逻辑，避免字符串语义被强制转换
}
