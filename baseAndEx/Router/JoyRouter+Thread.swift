import Foundation

extension JoyRouter {
    /**
     *  在主线程同步执行闭包并返回结果。
     *
     *  @param work 需要执行的任务闭包。
     *  @return 闭包执行结果。
     *  @warning 请避免在主线程中递归调用会导致死锁的逻辑。
     */
    func runOnMainSync<T>(_ work: () -> T) -> T {
        if Thread.isMainThread {
            return work()
        }
        return DispatchQueue.main.sync { work() }
    }
}
