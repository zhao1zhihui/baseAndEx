import Foundation
import UIKit

enum EventResult<Output> {
    case success(type: SuccessType, data: Output)
    case failure(reason: FailureReason)
}

enum SuccessType {
    case typeA, typeB
}

enum FailureReason: Error {
    case validationFailed
    case networkError
}

// MARK: - 异步节点协议
protocol AsyncEventNode {
    associatedtype Input
    associatedtype Output
    
    func preHandle(input: Input) async -> Input
    func shouldContinue(input: Input) async -> Bool
    func handle(input: Input) async -> EventResult<Output>
    func onComplete(result: EventResult<Output>) async
}

final class AnyAsyncEventNode {
    private let _preHandle: (Any) async -> Any
    private let _shouldContinue: (Any) async -> Bool
    private let _handle: (Any) async -> EventResult<Any>
    private let _onComplete: (EventResult<Any>) async -> Void
    
    init<N: AsyncEventNode>(_ node: N) {
        _preHandle = { input in
            guard let typedInput = input as? N.Input else { fatalError("Input type mismatch") }
            return await node.preHandle(input: typedInput)
        }
        _shouldContinue = { input in
            guard let typedInput = input as? N.Input else { fatalError("Input type mismatch") }
            return await node.shouldContinue(input: typedInput)
        }
        _handle = { input in
            guard let typedInput = input as? N.Input else { fatalError("Input type mismatch") }
            let result = await node.handle(input: typedInput)
            switch result {
            case .success(let type, let data):
                return .success(type: type, data: data as Any)
            case .failure(let reason):
                return .failure(reason: reason)
            }
        }
        _onComplete = { result in
            switch result {
            case .success(let type, let data):
                guard let typedData = data as? N.Output else { fatalError("Output type mismatch") }
                await node.onComplete(result: .success(type: type, data: typedData))
            case .failure(let reason):
                await node.onComplete(result: .failure(reason: .networkError))
            }
        }
    }
    
    func preHandle(input: Any) async -> Any { await _preHandle(input) }
    func shouldContinue(input: Any) async -> Bool { await _shouldContinue(input) }
    func handle(input: Any) async -> EventResult<Any> { await _handle(input) }
    func onComplete(result: EventResult<Any>) async { await _onComplete(result) }
}

final class AsyncEventChainManager {
    private var nodes: [AnyAsyncEventNode] = []
    
    // MARK: - 增加节点
    func addNode<N: AsyncEventNode>(_ node: N) {
        nodes.append(AnyAsyncEventNode(node))
    }
    
    func removeNode(at index: Int) {
        guard index >= 0 && index < nodes.count else { return }
        nodes.remove(at: index)
    }
    
    func insertNode<N: AsyncEventNode>(_ node: N, at index: Int) {
        guard index >= 0 && index <= nodes.count else { return }
        nodes.insert(AnyAsyncEventNode(node), at: index)
    }
    
    // MARK: - 执行链条
    func execute<Input>(with input: Input) async {
        await executeNodeRecursive(index: 0, input: input)
    }
    
    private func executeNodeRecursive(index: Int, input: Any) async {
        guard index < nodes.count else { return }
        let node = nodes[index]
        
        let preparedInput = await node.preHandle(input: input)
        guard await node.shouldContinue(input: preparedInput) else { return }
        
        let result = await node.handle(input: preparedInput)
        await node.onComplete(result: result)
        
        switch result {
        case .failure:
            return
        case .success(_, let output):
            await executeNodeRecursive(index: index + 1, input: output)
        }
    }
}

struct Model {
    var value: Int
    var description: String
}

// 异步节点
class AsyncNodeA: AsyncEventNode {
    typealias Input = String
    typealias Output = Model
    
    func preHandle(input: String) async -> String {
        return input + "->A"
    }
    
    func shouldContinue(input: String) async -> Bool { true }
    
    
    func handle(input: String) async -> EventResult<Model> {
        // 弹窗等待用户选择
        let userConfirmed = await showAlert(title: "Process Node A", message: "Do you want to proceed?")
        
        if userConfirmed {
            // 用户点击 Success
            let model = Model(value: input.count, description: input + " processed by AsyncA")
            return .success(type: .typeA, data: model)
        } else {
            // 用户点击 Cancel
            return .failure(reason: .validationFailed)
        }
    }
    
    func onComplete(result: EventResult<Model>) async {
        print("AsyncNodeA complete: \(result)")
    }
    
    // 异步弹窗辅助
    func showAlert(title: String, message: String) async -> Bool {
        await withCheckedContinuation { continuation in
            // 假设有一个全局的 UIWindow 或 ViewController 来弹出 UIKit alert
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in
                continuation.resume(returning: false)
            })
            alert.addAction(UIAlertAction(title: "Success", style: .default) { _ in
                continuation.resume(returning: true)
            })
            // 获取当前可用的 UIViewController
            if let rootVC = UIApplication.shared.windows.first?.rootViewController {
                rootVC.present(alert, animated: true)
            }
        }
    }
}

// 同步节点
class SyncNodeB: AsyncEventNode {
    typealias Input = Model
    typealias Output = Model
    
    func preHandle(input: Model) async -> Model {
        var m = input; m.description += "->B"; return m
    }
    
    func shouldContinue(input: Model) async -> Bool { true }
    
    func handle(input: Model) async -> EventResult<Model> {
        var m = input; m.value += 10; m.description += "->processedB"
        return .success(type: .typeB, data: m)
    }
    
    func onComplete(result: EventResult<Model>) async {
        print("SyncNodeB complete: \(result)")
    }
}
/**
 let manager = AsyncEventChainManager()
 manager.addNode(AsyncNodeA())  // 异步节点
 manager.addNode(SyncNodeB())   // 同步节点

 Task {
     await manager.execute(with: "Hello")
 }
 */

