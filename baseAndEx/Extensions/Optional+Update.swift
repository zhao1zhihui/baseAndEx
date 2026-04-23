//
//  Optional+Update.swift
//  baseAndEx
//
//  Created by wb-zhaozhihui on 2026/2/7.
//

import Foundation

extension Optional {
    // 在 Optional 有值时进行原地更新
    mutating func update(_ transform: (inout Wrapped) -> Void) {
        guard var value = self else { return }
        transform(&value)
        self = value
    }
}
