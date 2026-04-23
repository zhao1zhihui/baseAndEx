//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import XCTest  // 导入依赖

final class baseAndExUITests: XCTestCase {  // 定义最终类

    override func setUpWithError() throws {  // 代码块开始
// 说明此行逻辑

// 说明此行逻辑
        continueAfterFailure = false  // 赋值或初始化

// 赋值或初始化
    }  // 代码块结束

    override func tearDownWithError() throws {  // 代码块开始
// 说明此行逻辑
    }  // 代码块结束

    @MainActor  // 说明此行逻辑
    func testExample() throws {  // 定义函数
// 定义函数
        let app = XCUIApplication()  // 定义常量
        app.launch()  // 说明此行逻辑

// 说明此行逻辑
    }  // 代码块结束

    @MainActor  // 说明此行逻辑
    func testLaunchPerformance() throws {  // 定义函数
// 定义函数
        measure(metrics: [XCTApplicationLaunchMetric()]) {  // 代码块开始
            XCUIApplication().launch()  // 说明此行逻辑
        }  // 代码块结束
    }  // 代码块结束
}  // 代码块结束
