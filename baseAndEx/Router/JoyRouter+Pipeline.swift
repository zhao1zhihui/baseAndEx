import UIKit

extension JoyRouter {
    /**
     *  执行同步路由链（参数拦截 + 拦截器 + 跳转）。
     *
     *  @param request 路由请求。
     *  @return 路由执行结果。
     */
    func open(request: JoyRouteRequest) -> RouterResult {
        if !Thread.isMainThread {
            return runOnMainSync { self.open(request: request) }
        }

        let source = UIApplication.shared.topMostViewController
        guard let fromVC = source else { return .invalid }

        var finalRequest = request
        for interceptor in paramInterceptors {
            finalRequest = interceptor.intercept(finalRequest)
        }

        var trackContext = makeTrackContext(request: finalRequest, from: fromVC)
        analyticsReporter?.onRouteStart(trackContext)

        logger.log("open: \(finalRequest.originalURL.isEmpty ? "\(finalRequest.route)" : finalRequest.originalURL)")
        tracker.onStart(finalRequest)

        let result = runInterceptorsSync(finalRequest, from: fromVC) { [weak self] in
            let result = self?.performOpen(finalRequest, from: fromVC) ?? .invalid
            self?.tracker.onFinish(finalRequest, result: result)
            if case .failed(let error) = result {
                self?.errorHandler.handle(error, from: fromVC)
            }
            return result
        }

        fillTrackResult(&trackContext, result: result)
        analyticsReporter?.onRouteFinish(trackContext)
        return result
    }

    /**
     *  执行异步路由链（参数拦截 + 异步拦截器 + 跳转）。
     *
     *  @param request 路由请求。
     *  @return 路由执行结果。
     */
    func openAsync(request: JoyRouteRequest) async -> RouterResult {
        let source = await MainActor.run { UIApplication.shared.topMostViewController }
        guard let fromVC = source else { return .invalid }

        var finalRequest = request
        for interceptor in paramInterceptors {
            finalRequest = interceptor.intercept(finalRequest)
        }

        var trackContext = makeTrackContext(request: finalRequest, from: fromVC)
        analyticsReporter?.onRouteStart(trackContext)

        logger.log("openAsync: \(finalRequest.originalURL.isEmpty ? "\(finalRequest.route)" : finalRequest.originalURL)")
        tracker.onStart(finalRequest)

        let result = await runInterceptorsAsync(finalRequest, from: fromVC) { [weak self] in
            self?.performOpen(finalRequest, from: fromVC) ?? .invalid
        }

        tracker.onFinish(finalRequest, result: result)
        if case .failed(let error) = result {
            errorHandler.handle(error, from: fromVC)
        }

        fillTrackResult(&trackContext, result: result)
        analyticsReporter?.onRouteFinish(trackContext)
        return result
    }

    /**
     *  执行同步拦截器链。
     *
     *  @param request 路由请求。
     *  @param from 当前来源控制器。
     *  @param proceed 真正执行跳转的闭包。
     *  @return 拦截或跳转结果。
     */
    func runInterceptorsSync(
        _ request: JoyRouteRequest,
        from: UIViewController,
        proceed: @escaping () -> RouterResult
    ) -> RouterResult {
        let activeInterceptors = effectiveInterceptors(for: request)

        for interceptor in activeInterceptors {
            if shouldIgnoreInterceptor(interceptor, for: request) { continue }
            if !interceptor.shouldHandle(request) { continue }

            guard let syncInterceptor = interceptor as? RouterInterceptorAdapter else {
                return .blocked("Found async interceptor in sync chain")
            }

            let decision = syncInterceptor.interceptor.willOpen(request, from: from)
            switch decision {
            case .allow:
                continue

            case .block(let reason):
                let result: RouterResult = .blocked(reason)
                for i in activeInterceptors {
                    if shouldIgnoreInterceptor(i, for: request) { continue }
                    if !i.shouldHandle(request) { continue }
                    if let syncDid = i as? RouterInterceptorAdapter {
                        syncDid.interceptor.didOpen(request, result: result)
                    }
                }
                return result

            case .suspend(let token):
                RouterResumeStore.shared.save(request, token: token)
                lastSuspendedToken = token
                let result: RouterResult = .blocked("Suspended: \(token.id)")
                for i in activeInterceptors {
                    if shouldIgnoreInterceptor(i, for: request) { continue }
                    if !i.shouldHandle(request) { continue }
                    if let syncDid = i as? RouterInterceptorAdapter {
                        syncDid.interceptor.didOpen(request, result: result)
                    }
                }
                return result
            }
        }

        let result = proceed()
        for i in activeInterceptors {
            if shouldIgnoreInterceptor(i, for: request) { continue }
            if !i.shouldHandle(request) { continue }
            if let syncDid = i as? RouterInterceptorAdapter {
                syncDid.interceptor.didOpen(request, result: result)
            }
        }
        return result
    }

    /**
     *  执行异步拦截器链。
     *
     *  @param request 路由请求。
     *  @param from 当前来源控制器。
     *  @param proceed 真正执行跳转的闭包。
     *  @return 拦截或跳转结果。
     */
    func runInterceptorsAsync(
        _ request: JoyRouteRequest,
        from: UIViewController,
        proceed: @escaping () -> RouterResult
    ) async -> RouterResult {
        let activeInterceptors = effectiveInterceptors(for: request)

        for interceptor in activeInterceptors {
            if shouldIgnoreInterceptor(interceptor, for: request) { continue }
            if !interceptor.shouldHandle(request) { continue }

            let decision = await interceptor.willOpen(request, from: from)
            switch decision {
            case .allow:
                continue

            case .block(let reason):
                let result: RouterResult = .blocked(reason)
                for i in activeInterceptors {
                    if shouldIgnoreInterceptor(i, for: request) { continue }
                    if !i.shouldHandle(request) { continue }
                    await i.didOpen(request, result: result)
                }
                return result

            case .suspend(let token):
                RouterResumeStore.shared.save(request, token: token)
                lastSuspendedToken = token
                let result: RouterResult = .blocked("Suspended: \(token.id)")
                for i in activeInterceptors {
                    if shouldIgnoreInterceptor(i, for: request) { continue }
                    if !i.shouldHandle(request) { continue }
                    await i.didOpen(request, result: result)
                }
                return result
            }
        }

        let result = proceed()
        for i in activeInterceptors {
            if shouldIgnoreInterceptor(i, for: request) { continue }
            if !i.shouldHandle(request) { continue }
            await i.didOpen(request, result: result)
        }
        return result
    }

    /**
     *  判断当前请求是否忽略某个拦截器。
     *
     *  @param interceptor 拦截器实例。
     *  @param request 路由请求。
     *  @return `true` 表示跳过该拦截器。
     */
    func shouldIgnoreInterceptor(_ interceptor: RouterUnifiedInterceptor, for request: JoyRouteRequest) -> Bool {
        let routeKey = routeKeyString(for: request)
        if routeKey.isEmpty { return false }
        return interceptorIgnoreMap[interceptor.key]?.contains(routeKey) ?? false
    }

    /**
     *  生成用于拦截器忽略规则匹配的路由 key。
     *
     *  @param request 路由请求。
     *  @return 匹配规则使用的 key。
     */
    func routeKeyString(for request: JoyRouteRequest) -> String {
        switch request.route {
        case .native(let page): return page.rawValue
        case .web: return "web"
        case .safari: return "safari"
        case .external: return "external"
        }
    }

    /**
     *  计算当前请求的有效拦截器链（全局链 + 路由策略插入）。
     *
     *  @param request 路由请求。
     *  @return 可执行的拦截器数组。
     */
    func effectiveInterceptors(for request: JoyRouteRequest) -> [RouterUnifiedInterceptor] {
        // 先筛出命中的策略。
        let matchedPolicies = interceptorPolicies.filter { $0.matcher.matches(request) }

        // 汇总需要跳过的全局拦截器 id。
        let skipIDs = matchedPolicies.reduce(into: Set<String>()) { partial, policy in
            partial.formUnion(policy.skipInterceptorIDs)
        }

        // 先构建基础链：全局链 - skip。
        var chain = interceptors.filter { !skipIDs.contains($0.id) }

        // 再按策略添加顺序执行插入规则。
        for policy in matchedPolicies {
            for rule in policy.insertRules {
                insert(rule: rule, into: &chain)
            }
        }
        return chain
    }

    /**
     *  将单条插入规则应用到拦截器链。
     *
     *  @param rule 插入规则。
     *  @param chain 当前拦截器链（inout）。
     */
    func insert(rule: RouterInterceptorInsertRule, into chain: inout [RouterUnifiedInterceptor]) {
        switch rule.position {
        case .first:
            chain.insert(rule.interceptor, at: 0)
        case .last:
            chain.append(rule.interceptor)
        case .index(let index):
            let safeIndex = max(0, min(index, chain.count))
            chain.insert(rule.interceptor, at: safeIndex)
        case .before(let anchorID):
            if let index = chain.firstIndex(where: { $0.id == anchorID }) {
                chain.insert(rule.interceptor, at: index)
            } else {
                chain.append(rule.interceptor)
            }
        case .after(let anchorID):
            if let index = chain.firstIndex(where: { $0.id == anchorID }) {
                chain.insert(rule.interceptor, at: index + 1)
            } else {
                chain.append(rule.interceptor)
            }
        }
    }
}
