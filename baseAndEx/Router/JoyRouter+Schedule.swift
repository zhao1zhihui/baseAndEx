import UIKit

extension JoyRouter {
    /**
     *  恢复挂起链路。
     *
     *  @param token 挂起时返回的恢复令牌。
     *  @param completion 路由结束回调。
     *  @return 可等待结果的 Task。
     */
    @discardableResult
    func resume(_ token: RouterResumeToken, completion: ((RouterResult) -> Void)? = nil) -> Task<RouterResult, Never> {
        Task { [weak self] in
            guard let self else { return .invalid }

            guard let request = RouterResumeStore.shared.resume(token) else {
                let result: RouterResult = .invalid
                if let completion { await MainActor.run { completion(result) } }
                return result
            }

            var tokenMatched = false
            scheduleLock.sync {
                if currentSuspendedToken?.id == token.id {
                    tokenMatched = true
                    currentSuspendedToken = nil
                }
            }

            guard tokenMatched else {
                let result: RouterResult = .blocked("Resume token not active")
                if let completion { await MainActor.run { completion(result) } }
                return result
            }

            let result = await self.executeRequestOnMain(request)
            if let completion { await MainActor.run { completion(result) } }

            var nextJob: PendingRouteJob?
            scheduleLock.sync {
                if let suspended = lastSuspendedToken {
                    // 当前链路再次挂起，保持占用，不出队。
                    currentSuspendedToken = suspended
                    return
                }
                if pendingJobs.isEmpty {
                    isRouteRunning = false
                } else {
                    nextJob = pendingJobs.removeFirst()
                }
            }

            if let job = nextJob {
                self.start(job: job)
            }
            return result
        }
    }

    /**
     *  路由统一调度入口。
     *
     *  @param request 标准化后的路由请求。
     *  @param completion 路由结束回调。
     *  @return 可等待结果的 Task。
     */
    func open(request: JoyRouteRequest, completion: ((RouterResult) -> Void)?) -> Task<RouterResult, Never> {
        Task { [weak self] in
            guard let self else { return .invalid }
            return await withCheckedContinuation { continuation in
                let job = PendingRouteJob(
                    request: request,
                    completion: completion,
                    resolve: { result in
                        continuation.resume(returning: result)
                    }
                )
                enqueue(job)
            }
        }
    }

    /**
     *  将任务放入调度器。
     *
     *  @param job 待执行路由任务。
     */
    func enqueue(_ job: PendingRouteJob) {
        var shouldStartNow = false
        var rejected = false

        scheduleLock.sync {
            if isRouteRunning {
                switch schedulePolicy {
                case .rejectWhenBusy:
                    rejected = true
                case .queueFIFO:
                    pendingJobs.append(job)
                }
                return
            }

            isRouteRunning = true
            shouldStartNow = true
        }

        if rejected {
            let result: RouterResult = .blocked("Router busy")
            Task { @MainActor in job.completion?(result) }
            job.resolve(result)
            return
        }

        if shouldStartNow {
            start(job: job)
        }
    }

    /**
     *  启动并执行单个任务。
     *
     *  @param job 当前需要执行的任务。
     */
    func start(job: PendingRouteJob) {
        Task { [weak self] in
            guard let self else {
                let result: RouterResult = .invalid
                if let completion = job.completion { await MainActor.run { completion(result) } }
                job.resolve(result)
                return
            }

            let result = await self.executeRequestOnMain(job.request)
            if let completion = job.completion { await MainActor.run { completion(result) } }
            job.resolve(result)

            var nextJob: PendingRouteJob?
            scheduleLock.sync {
                if let suspended = lastSuspendedToken {
                    // resume 前不放行下一条。
                    currentSuspendedToken = suspended
                    return
                }
                if pendingJobs.isEmpty {
                    isRouteRunning = false
                } else {
                    nextJob = pendingJobs.removeFirst()
                }
            }

            if let next = nextJob {
                start(job: next)
            }
        }
    }

    /**
     *  执行请求并自动选择同步/异步拦截链。
     *
     *  @param request 当前路由请求。
     *  @return 路由执行结果。
     */
    func executeRequest(_ request: JoyRouteRequest) async -> RouterResult {
        lastSuspendedToken = nil
        if hasAsyncInterceptor(for: request) {
            return await openAsync(request: request)
        }
        return open(request: request)
    }

    /**
     *  在主线程执行请求。
     *
     *  @param request 当前路由请求。
     *  @return 路由执行结果。
     */
    @MainActor
    func executeRequestOnMain(_ request: JoyRouteRequest) async -> RouterResult {
        await executeRequest(request)
    }

    /**
     *  判断请求是否命中异步拦截器。
     *
     *  @param request 当前路由请求。
     *  @return `true` 表示需要走异步链。
     */
    func hasAsyncInterceptor(for request: JoyRouteRequest) -> Bool {
        for interceptor in interceptors {
            if shouldIgnoreInterceptor(interceptor, for: request) { continue }
            if !interceptor.shouldHandle(request) { continue }
            if interceptor.executionType == .async { return true }
        }
        return false
    }
}
