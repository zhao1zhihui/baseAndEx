import UIKit
import Combine

/**
 *  路由核心入口。
 *
 *  @discussion
 *  提供 URL/Native 跳转、拦截器编排、调度和埋点能力。
 */
final class JoyRouter {
    static let shared = JoyRouter()

    /**
     *  路由全局配置。
     */
    struct Config {
        var appSchemes: [String]
        var webSchemes: [String]
        var openWebInSafariByDefault: Bool

        static let `default` = Config(
            appSchemes: ["joycredit"],
            webSchemes: ["http", "https"],
            openWebInSafariByDefault: false
        )
    }

    var interceptors: [RouterUnifiedInterceptor] = []
    var paramInterceptors: [RouterParamInterceptor] = []
    var interceptorPolicies: [RouterInterceptorPolicy] = []
    var config: Config = .default
    var interceptorIgnoreMap: [RouterInterceptorKey: Set<String>] = [:]
    var logger: RouterLogger = ConsoleRouterLogger()
    var tracker: RouterTracker = ConsoleRouterTracker()
    var errorHandler: RouterErrorHandler = ConsoleRouterErrorHandler()
    var analyticsReporter: RouterAnalyticsReporter? = ConsoleRouterAnalyticsReporter()
    var schedulePolicy: RouterSchedulePolicy = .queueFIFO

    /**
     *  路由待执行任务。
     */
    struct PendingRouteJob {
        let request: JoyRouteRequest
        let completion: ((RouterResult) -> Void)?
        let resolve: (RouterResult) -> Void
    }

    let scheduleLock = DispatchQueue(label: "joy.router.schedule.lock")
    var pendingJobs: [PendingRouteJob] = []
    var isRouteRunning: Bool = false
    var currentSuspendedToken: RouterResumeToken?
    var lastSuspendedToken: RouterResumeToken?

    private init() {}

    /**
     *  添加同步拦截器。
     *
     *  @param interceptor 需要添加的同步拦截器。
     */
    func addInterceptor(_ interceptor: RouterInterceptor) {
        interceptors.append(RouterInterceptorAdapter(interceptor: interceptor))
    }

    /**
     *  添加异步拦截器。
     *
     *  @param interceptor 需要添加的统一拦截器。
     */
    func addInterceptor(_ interceptor: RouterUnifiedInterceptor) {
        interceptors.append(interceptor)
    }

    /**
     *  添加路由级拦截器策略。
     *
     *  @param policy 路由匹配与插入/跳过规则。
     */
    func addInterceptorPolicy(_ policy: RouterInterceptorPolicy) {
        interceptorPolicies.append(policy)
    }

    /**
     *  添加参数拦截器。
     *
     *  @param interceptor 参数改写拦截器。
     */
    func addParamInterceptor(_ interceptor: RouterParamInterceptor) {
        paramInterceptors.append(interceptor)
    }

    /**
     *  为指定请求创建恢复令牌。
     *
     *  @param request 将来需要恢复执行的路由请求。
     *  @return 可用于 resume 的令牌。
     */
    func makeResumeToken(for request: JoyRouteRequest) -> RouterResumeToken {
        RouterResumeStore.shared.save(request)
    }

    /**
     *  通过 Native 枚举 + 参数发起路由。
     *
     *  @param page 原生页面枚举。
     *  @param params 路由参数。
     *  @param presentation 展示方式（push/present/root）。
     *  @param animated 是否使用动画。
     *  @param analyticsBizParams 业务埋点扩展参数。
     *  @param completion 路由结束回调。
     *  @return 可等待结果的 Task。
     */
    @discardableResult
    func open(
        native page: NativeRoute,
        params: [String: String] = [:],
        presentation: RouterPresentation = .push,
        animated: Bool = true,
        analyticsBizParams: [String: String] = [:],
        completion: ((RouterResult) -> Void)? = nil
    ) -> Task<RouterResult, Never> {
        var query = params
        query["page"] = page.rawValue
        let request = JoyRouteRequest(
            originalURL: "joycredit://native?page=\(page.rawValue)",
            route: .native(page: page),
            params: query,
            analyticsBizParams: analyticsBizParams,
            presentation: presentation,
            animated: animated
        )
        return open(request: request, completion: completion)
    }

    /**
     *  通过 URL 发起路由。
     *
     *  @param urlString 原始路由 URL 字符串。
     *  @param presentation 展示方式（push/present/root）。
     *  @param animated 是否使用动画。
     *  @param analyticsBizParams 业务埋点扩展参数。
     *  @param completion 路由结束回调。
     *  @return 可等待结果的 Task。
     */
    @discardableResult
    func open(
        urlString: String,
        presentation: RouterPresentation = .push,
        animated: Bool = true,
        analyticsBizParams: [String: String] = [:],
        completion: ((RouterResult) -> Void)? = nil
    ) -> Task<RouterResult, Never> {
        let request = buildRequest(
            from: urlString,
            presentation: presentation,
            animated: animated,
            analyticsBizParams: analyticsBizParams
        )
        return open(request: request, completion: completion)
    }

    /**
     *  通过 URL 发起路由并返回不失败的 Publisher。
     *
     *  @param urlString 原始路由 URL 字符串。
     *  @param presentation 展示方式。
     *  @param animated 是否使用动画。
     *  @param analyticsBizParams 业务埋点扩展参数。
     *  @return 输出 RouterResult 的 Publisher。
     */
    func openPublisher(
        urlString: String,
        presentation: RouterPresentation = .push,
        animated: Bool = true,
        analyticsBizParams: [String: String] = [:]
    ) -> AnyPublisher<RouterResult, Never> {
        Future { promise in
            Task {
                let result = await self.open(
                    urlString: urlString,
                    presentation: presentation,
                    animated: animated,
                    analyticsBizParams: analyticsBizParams
                ).value
                promise(.success(result))
            }
        }
        .eraseToAnyPublisher()
    }

    /**
     *  通过 Native 枚举 + 参数发起路由并返回不失败的 Publisher。
     *
     *  @param page 原生页面枚举。
     *  @param params 路由参数。
     *  @param presentation 展示方式。
     *  @param animated 是否使用动画。
     *  @param analyticsBizParams 业务埋点扩展参数。
     *  @return 输出 RouterResult 的 Publisher。
     */
    func openPublisher(
        native page: NativeRoute,
        params: [String: String] = [:],
        presentation: RouterPresentation = .push,
        animated: Bool = true,
        analyticsBizParams: [String: String] = [:]
    ) -> AnyPublisher<RouterResult, Never> {
        Future { promise in
            Task {
                let result = await self.open(
                    native: page,
                    params: params,
                    presentation: presentation,
                    animated: animated,
                    analyticsBizParams: analyticsBizParams
                ).value
                promise(.success(result))
            }
        }
        .eraseToAnyPublisher()
    }

    /**
     *  通过 URL 发起路由并返回可失败的 Publisher。
     *
     *  @param urlString 原始路由 URL 字符串。
     *  @param presentation 展示方式。
     *  @param animated 是否使用动画。
     *  @param analyticsBizParams 业务埋点扩展参数。
     *  @return 成功输出 RouterResult，失败输出 RouterError 的 Publisher。
     */
    func openPublisherThrowing(
        urlString: String,
        presentation: RouterPresentation = .push,
        animated: Bool = true,
        analyticsBizParams: [String: String] = [:]
    ) -> AnyPublisher<RouterResult, RouterError> {
        Future { promise in
            Task {
                let result = await self.open(
                    urlString: urlString,
                    presentation: presentation,
                    animated: animated,
                    analyticsBizParams: analyticsBizParams
                ).value

                if case .failed(let error) = result {
                    promise(.failure(error))
                } else if case .invalid = result {
                    promise(.failure(.invalidURL(urlString)))
                } else {
                    promise(.success(result))
                }
            }
        }
        .receive(on: DispatchQueue.main)
        .eraseToAnyPublisher()
    }

    /**
     *  通过 Native 枚举 + 参数发起路由并返回可失败的 Publisher。
     *
     *  @param page 原生页面枚举。
     *  @param params 路由参数。
     *  @param presentation 展示方式。
     *  @param animated 是否使用动画。
     *  @param analyticsBizParams 业务埋点扩展参数。
     *  @return 成功输出 RouterResult，失败输出 RouterError 的 Publisher。
     */
    func openPublisherThrowing(
        native page: NativeRoute,
        params: [String: String] = [:],
        presentation: RouterPresentation = .push,
        animated: Bool = true,
        analyticsBizParams: [String: String] = [:]
    ) -> AnyPublisher<RouterResult, RouterError> {
        Future { promise in
            Task {
                let result = await self.open(
                    native: page,
                    params: params,
                    presentation: presentation,
                    animated: animated,
                    analyticsBizParams: analyticsBizParams
                ).value

                if case .failed(let error) = result {
                    promise(.failure(error))
                } else if case .invalid = result {
                    promise(.failure(.routeNotFound("invalid")))
                } else {
                    promise(.success(result))
                }
            }
        }
        .receive(on: DispatchQueue.main)
        .eraseToAnyPublisher()
    }
}
