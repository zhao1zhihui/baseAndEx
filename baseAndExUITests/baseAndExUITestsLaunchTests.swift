//
// 说明此行逻辑
// 说明此行逻辑
//
// 说明此行逻辑
//

import XCTest  // 导入依赖

final class baseAndExUITestsLaunchTests: XCTestCase {  // 定义最终类

    override class var runsForEachTargetApplicationUIConfiguration: Bool {  // 代码块开始
        true  // 说明此行逻辑
    }  // 代码块结束

    override func setUpWithError() throws {  // 代码块开始
        continueAfterFailure = false  // 赋值或初始化
    }  // 代码块结束

    @MainActor  // 说明此行逻辑
    func testLaunch() throws {  // 定义函数
        let app = XCUIApplication()  // 定义常量
        app.launch()  // 说明此行逻辑

// 说明此行逻辑
// 说明此行逻辑

        let attachment = XCTAttachment(screenshot: app.screenshot())  // 定义常量
        attachment.name = "Launch Screen"  // 赋值或初始化
        attachment.lifetime = .keepAlways  // 赋值或初始化
        add(attachment)  // 说明此行逻辑
    }  // 代码块结束
}  // 代码块结束
