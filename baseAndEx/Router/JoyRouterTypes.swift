import UIKit
import Combine

/**
 *  路由参数绑定协议。
 *
 *  @discussion
 *  页面实现该协议后，可在路由落地时接收字典参数。
 */
protocol RouteParamBindable: AnyObject {
    func bind(params: [String: String])
}

/**
 *  路由参数模型绑定协议。
 *
 *  @discussion
 *  页面实现该协议后，可把路由参数解码为指定模型并完成绑定。
 */
protocol RouteParamModelBindable: AnyObject {
    associatedtype Model: Decodable
    func bind(model: Model)
    static func model(from params: [String: String]) -> Model?
}

extension RouteParamModelBindable {
    /**
     *  从参数字典解析模型。
     *
     *  @param params 路由参数字典。
     *  @return 解码后的模型对象。
     */
    static func model(from params: [String: String]) -> Model? {
        SafeDecoding.decodeFromParams(Model.self, params: params)
    }

    /**
     *  使用参数自动解码并回调到 bind(model:)。
     *
     *  @param params 路由参数字典。
     */
    func bindModel(params: [String: String]) {
        guard let model = Self.model(from: params) else { return }
        bind(model: model)
    }
}

/**
 *  路由展示方式。
 */
enum RouterPresentation {
    case push
    case present
    case root
}

/**
 *  路由目标类型。
 */
enum JoyRoute {
    case native(page: NativeRoute)
    case web(url: String)
    case safari(url: String)
    case external(url: String)
}

/**
 *  路由强类型分类。
 */
enum JoyRouteKind: String, CaseIterable {
    case native
    case web
    case safari
    case external
}

/**
 *  拦截器分类 Key。
 *
 *  @discussion
 *  用于全局忽略规则和分组管理。
 */
enum RouterInterceptorKey: String, CaseIterable {
    case login
    case analytics
    case permission
    case other
}

/**
 *  原生页面路由枚举。
 */
enum NativeRoute: String {
    case home
    case userDetail
    case exampleHub
    case exampleManualBind
    case exampleModelBind

    /**
     *  根据场景枚举构建页面控制器。
     *
     *  @param params 路由参数字典。
     *  @return 对应的页面控制器。
     */
    func buildViewController(params: [String: String]) -> UIViewController? {
        switch self {
        case .home:
            return ViewController()
        case .userDetail:
            return UserDetailViewController(userId: params["id"] ?? "")
        case .exampleHub:
            return RouteExampleHubViewController()
        case .exampleManualBind:
            return RouteExampleManualBindViewController()
        case .exampleModelBind:
            return RouteExampleModelBindViewController()
        }
    }
}

/**
 *  标准路由请求模型。
 */
struct JoyRouteRequest {
    let originalURL: String
    var route: JoyRoute
    var params: [String: String]
    var analyticsBizParams: [String: String]
    var presentation: RouterPresentation
    var animated: Bool
}

/**
 *  路由埋点上下文。
 */
struct RouterTrackContext {
    let traceID: String
    let fromPage: String
    let toPage: String
    let originalURL: String
    let params: [String: String]
    let bizExt: [String: String]
    let presentation: RouterPresentation
    let startAt: Date
    var endAt: Date?
    var result: RouterResult?
    var error: RouterError?

    var durationMs: Int? {
        guard let endAt else { return nil }
        return Int(endAt.timeIntervalSince(startAt) * 1000)
    }

    var payload: [String: String] {
        var dict: [String: String] = [
            "traceId": traceID,
            "fromPage": fromPage,
            "toPage": toPage,
            "url": originalURL,
            "presentation": "\(presentation)",
            "startAt": "\(Int(startAt.timeIntervalSince1970 * 1000))"
        ]

        params.forEach { dict["route.\($0.key)"] = $0.value }
        bizExt.forEach { dict["biz.\($0.key)"] = $0.value }

        if let endAt { dict["endAt"] = "\(Int(endAt.timeIntervalSince1970 * 1000))" }
        if let durationMs { dict["durationMs"] = "\(durationMs)" }
        if let result { dict["result"] = "\(result)" }
        if let error { dict["error"] = "\(error)" }
        if let result, let errorCode = result.analyticsErrorCode { dict["errorCode"] = errorCode }
        if let result, let errorMessage = result.analyticsErrorMessage { dict["errorMessage"] = errorMessage }

        return dict
    }
}

/**
 *  拦截器前置决策结果。
 */
enum RouterInterceptorDecision {
    case allow
    case block(reason: String)
    case suspend(token: RouterResumeToken)
}

/**
 *  拦截器执行类型。
 */
enum RouterInterceptorExecutionType {
    case sync
    case async
}

/**
 *  路由调度策略。
 */
enum RouterSchedulePolicy {
    case rejectWhenBusy
    case queueFIFO
}

/**
 *  旧版同步拦截器协议。
 *
 *  @discussion
 *  通过 `RouterInterceptorAdapter` 适配到统一异步协议。
 */
protocol RouterInterceptor {
    func willOpen(_ request: JoyRouteRequest, from: UIViewController) -> RouterInterceptorDecision
    func didOpen(_ request: JoyRouteRequest, result: RouterResult)
}

extension RouterInterceptor {}

/**
 *  统一拦截器协议。
 *
 *  @discussion
 *  支持同步/异步混合编排，路由内统一使用该协议执行链路。
 */
protocol RouterUnifiedInterceptor {
    /// 拦截器唯一标识，用于插入锚点与忽略规则匹配。
    var id: String { get }
    var key: RouterInterceptorKey { get }
    var executionType: RouterInterceptorExecutionType { get }
    func willOpen(_ request: JoyRouteRequest, from: UIViewController) async -> RouterInterceptorDecision
    func didOpen(_ request: JoyRouteRequest, result: RouterResult) async
    func shouldHandle(_ request: JoyRouteRequest) -> Bool
}

extension RouterUnifiedInterceptor {
    var id: String { key.rawValue }
    func shouldHandle(_ request: JoyRouteRequest) -> Bool { true }
    var executionType: RouterInterceptorExecutionType { .async }
}

/**
 *  同步拦截器适配器。
 *
 *  @discussion
 *  将 `RouterInterceptor` 包装为 `RouterUnifiedInterceptor`。
 */
struct RouterInterceptorAdapter: RouterUnifiedInterceptor {
    let interceptor: RouterInterceptor
    var id: String { "adapter.\(String(describing: type(of: interceptor)))" }
    var key: RouterInterceptorKey { .other }
    var executionType: RouterInterceptorExecutionType { .sync }

    func willOpen(_ request: JoyRouteRequest, from: UIViewController) async -> RouterInterceptorDecision {
        interceptor.willOpen(request, from: from)
    }

    func didOpen(_ request: JoyRouteRequest, result: RouterResult) async {
        interceptor.didOpen(request, result: result)
    }

    func shouldHandle(_ request: JoyRouteRequest) -> Bool { true }
}

/**
 *  拦截器插入位置定义。
 *
 *  @discussion
 *  通过锚点 id（before/after）可将路由专属拦截器插入到全局拦截器链任意位置。
 */
enum RouterInterceptorInsertPosition {
    case first
    case last
    case index(Int)
    case before(String)
    case after(String)
}

/**
 *  单条拦截器插入规则。
 */
struct RouterInterceptorInsertRule {
    let interceptor: RouterUnifiedInterceptor
    let position: RouterInterceptorInsertPosition
}

/**
 *  路由匹配器。
 *
 *  @discussion
 *  任一条件为空表示不限制；全部非空条件都满足时才命中。
 */
struct RouterRouteMatcher {
    var schemes: Set<String>?
    var hosts: Set<String>?
    var paths: Set<String>?
    var nativePages: Set<NativeRoute>?
    var routeKinds: Set<JoyRouteKind>?

    init(
        schemes: Set<String>? = nil,
        hosts: Set<String>? = nil,
        paths: Set<String>? = nil,
        nativePages: Set<NativeRoute>? = nil,
        routeKinds: Set<JoyRouteKind>? = nil
    ) {
        self.schemes = schemes
        self.hosts = hosts
        self.paths = paths
        self.nativePages = nativePages
        self.routeKinds = routeKinds
    }

    /**
     *  判断当前请求是否匹配。
     *
     *  @param request 路由请求。
     *  @return `true` 表示命中该匹配器。
     */
    func matches(_ request: JoyRouteRequest) -> Bool {
        if let routeKinds, !routeKinds.contains(request.route.kind) {
            return false
        }

        if let nativePages {
            guard case .native(let page) = request.route, nativePages.contains(page) else {
                return false
            }
        }

        guard let url = URL(string: request.originalURL) else {
            // originalURL 非法时仅按 route 维度匹配。
            return true
        }

        if let schemes {
            let lower = url.scheme?.lowercased() ?? ""
            if !schemes.map({ $0.lowercased() }).contains(lower) { return false }
        }

        if let hosts {
            let lower = url.host?.lowercased() ?? ""
            if !hosts.map({ $0.lowercased() }).contains(lower) { return false }
        }

        if let paths {
            let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")).lowercased()
            if !paths.map({ $0.lowercased() }).contains(path) { return false }
        }

        return true
    }
}

/**
 *  路由拦截器策略。
 *
 *  @discussion
 *  - `skipInterceptorIDs`：移除全局链中指定 id 的拦截器。
 *  - `insertRules`：按顺序插入路由专属拦截器。
 */
struct RouterInterceptorPolicy {
    let matcher: RouterRouteMatcher
    let skipInterceptorIDs: Set<String>
    let insertRules: [RouterInterceptorInsertRule]

    init(
        matcher: RouterRouteMatcher,
        skipInterceptorIDs: Set<String> = [],
        insertRules: [RouterInterceptorInsertRule] = []
    ) {
        self.matcher = matcher
        self.skipInterceptorIDs = skipInterceptorIDs
        self.insertRules = insertRules
    }
}

extension JoyRoute {
    /// 路由强类型分类（用于匹配器 routeKinds）。
    var kind: JoyRouteKind {
        switch self {
        case .native: return .native
        case .web: return .web
        case .safari: return .safari
        case .external: return .external
        }
    }
}

/**
 *  参数拦截器协议。
 *
 *  @discussion
 *  在真正执行路由前，可统一改写或补充参数。
 */
protocol RouterParamInterceptor {
    func intercept(_ request: JoyRouteRequest) -> JoyRouteRequest
}

/**
 *  路由执行结果。
 */
enum RouterResult {
    case handled
    case notFound
    case invalid
    case blocked(String)
    case failed(RouterError)
}

extension RouterResult {
    var analyticsErrorCode: String? {
        switch self {
        case .blocked(let reason):
            if reason == "Router busy" { return "R001" }
            if reason == "Resume token not active" { return "R002" }
            if reason.hasPrefix("Suspended:") { return "R003" }
            return "R099"
        case .failed(let error):
            switch error {
            case .invalidURL: return "R101"
            case .schemeNotAllowed: return "R102"
            case .routeNotFound: return "R103"
            case .cannotOpenURL: return "R104"
            }
        case .invalid:
            return "R105"
        case .notFound:
            return "R106"
        case .handled:
            return nil
        }
    }

    var analyticsErrorMessage: String? {
        switch self {
        case .blocked(let reason): return reason
        case .failed(let error): return "\(error)"
        case .invalid: return "invalid request context"
        case .notFound: return "route not found"
        case .handled: return nil
        }
    }
}

/**
 *  路由错误定义。
 */
enum RouterError: Error {
    case invalidURL(String)
    case schemeNotAllowed(String)
    case routeNotFound(String)
    case cannotOpenURL(String)
}

/**
 *  路由日志协议。
 */
protocol RouterLogger {
    func log(_ message: String)
}

/**
 *  控制台日志实现。
 */
struct ConsoleRouterLogger: RouterLogger {
    func log(_ message: String) {
        print("[JoyRouter] \(message)")
    }
}

/**
 *  路由过程跟踪协议。
 */
protocol RouterTracker {
    func onStart(_ request: JoyRouteRequest)
    func onFinish(_ request: JoyRouteRequest, result: RouterResult)
}

/**
 *  路由埋点上报协议。
 */
protocol RouterAnalyticsReporter {
    func onRouteStart(_ context: RouterTrackContext)
    func onRouteFinish(_ context: RouterTrackContext)
}

/**
 *  控制台埋点实现。
 */
struct ConsoleRouterAnalyticsReporter: RouterAnalyticsReporter {
    func onRouteStart(_ context: RouterTrackContext) {
        print("[JoyRouter][Analytics] start id=\(context.traceID) from=\(context.fromPage) to=\(context.toPage) params=\(context.params)")
    }

    func onRouteFinish(_ context: RouterTrackContext) {
        print("[JoyRouter][Analytics] finish id=\(context.traceID) result=\(String(describing: context.result)) error=\(String(describing: context.error)) cost=\(context.durationMs ?? -1)ms")
    }
}

/**
 *  控制台路由追踪实现。
 */
struct ConsoleRouterTracker: RouterTracker {
    func onStart(_ request: JoyRouteRequest) {
        print("[JoyRouter][Track] start: \(request.originalURL)")
    }

    func onFinish(_ request: JoyRouteRequest, result: RouterResult) {
        print("[JoyRouter][Track] finish: \(request.originalURL) -> \(result)")
    }
}

/**
 *  路由错误处理协议。
 */
protocol RouterErrorHandler {
    func handle(_ error: RouterError, from: UIViewController?)
}

/**
 *  控制台错误处理实现。
 */
struct ConsoleRouterErrorHandler: RouterErrorHandler {
    func handle(_ error: RouterError, from: UIViewController?) {
        print("[JoyRouter][Error] \(error)")
    }
}

/**
 *  路由恢复令牌。
 */
struct RouterResumeToken {
    let id: UUID
}

/**
 *  挂起链路请求存储。
 *
 *  @discussion
 *  suspend 时保存请求，resume 时按 token 恢复。
 */
final class RouterResumeStore {
    static let shared = RouterResumeStore()
    private init() {}

    private var store: [UUID: JoyRouteRequest] = [:]

    /**
     *  保存请求并返回新令牌。
     *
     *  @param request 需要保存的路由请求。
     *  @return 新生成的恢复令牌。
     */
    func save(_ request: JoyRouteRequest) -> RouterResumeToken {
        let token = RouterResumeToken(id: UUID())
        store[token.id] = request
        return token
    }

    /**
     *  使用外部令牌保存请求。
     *
     *  @param request 需要保存的路由请求。
     *  @param token 外部传入的恢复令牌。
     */
    func save(_ request: JoyRouteRequest, token: RouterResumeToken) {
        store[token.id] = request
    }

    /**
     *  取回并移除对应令牌的请求。
     *
     *  @param token 恢复令牌。
     *  @return 对应的路由请求。
     */
    func resume(_ token: RouterResumeToken) -> JoyRouteRequest? {
        let req = store[token.id]
        store[token.id] = nil
        return req
    }
}
