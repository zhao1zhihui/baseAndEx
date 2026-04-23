import Foundation

extension JoyRouter {
    /**
     *  将原始 URL 字符串转换为标准路由请求。
     *
     *  @param urlString 原始 URL 字符串。
     *  @param presentation 路由展示方式。
     *  @param animated 是否开启动画。
     *  @param analyticsBizParams 业务埋点参数。
     *  @return 标准化后的路由请求对象。
     */
    func buildRequest(
        from urlString: String,
        presentation: RouterPresentation,
        animated: Bool,
        analyticsBizParams: [String: String] = [:]
    ) -> JoyRouteRequest {
        // 保留原始字符串，后续统一作为 originalURL 上报。
        let resolved = urlString

        // URL 解析失败时，尝试按 NativeRoute 短链匹配；匹配不到则降级外链。
        guard let url = URL(string: resolved) else {
            return buildInvalidURLRequest(
                resolved: resolved,
                presentation: presentation,
                animated: animated,
                analyticsBizParams: analyticsBizParams
            )
        }

        // 先按 Scheme 归类，再进入对应分支，避免层层 if 判断。
        switch classifyScheme(of: url) {
        case .web:
            return makeRequest(
                originalURL: resolved,
                route: .web(url: resolved),
                params: [:],
                presentation: presentation,
                animated: animated,
                analyticsBizParams: analyticsBizParams
            )
        case .app:
            return buildAppSchemeRequest(
                url: url,
                resolved: resolved,
                presentation: presentation,
                animated: animated,
                analyticsBizParams: analyticsBizParams
            )
        case .none:
            return buildNoSchemeRequest(
                url: url,
                resolved: resolved,
                presentation: presentation,
                animated: animated,
                analyticsBizParams: analyticsBizParams
            )
        case .other:
            // 非白名单 scheme 统一按 external 处理。
            return makeRequest(
                originalURL: resolved,
                route: .external(url: resolved),
                params: url.queryParameters ?? [:],
                presentation: presentation,
                animated: animated,
                analyticsBizParams: analyticsBizParams
            )
        }
    }

    /**
     *  解析业务 scheme（如 joycredit://）请求。
     *
     *  @param url 已解析的 URL 对象。
     *  @param resolved 原始 URL 字符串。
     *  @param presentation 路由展示方式。
     *  @param animated 是否开启动画。
     *  @param analyticsBizParams 业务埋点参数。
     *  @return 标准化后的路由请求对象。
     */
    func buildAppSchemeRequest(
        url: URL,
        resolved: String,
        presentation: RouterPresentation,
        animated: Bool,
        analyticsBizParams: [String: String]
    ) -> JoyRouteRequest {
        let host = url.host ?? ""
        let params = url.queryParameters ?? [:]

        switch host {
        case "native":
            guard let pageName = params["page"], let scene = NativeRoute(rawValue: pageName) else {
                return makeRequest(
                    originalURL: resolved,
                    route: .external(url: resolved),
                    params: params,
                    presentation: presentation,
                    animated: animated,
                    analyticsBizParams: analyticsBizParams
                )
            }
            return makeRequest(
                originalURL: resolved,
                route: .native(page: scene),
                params: params,
                presentation: presentation,
                animated: animated,
                analyticsBizParams: analyticsBizParams
            )

        case "webView":
            guard let raw = params["url"] else {
                return makeRequest(
                    originalURL: resolved,
                    route: .external(url: resolved),
                    params: params,
                    presentation: presentation,
                    animated: animated,
                    analyticsBizParams: analyticsBizParams
                )
            }
            let decoded = raw.urlQueryDecoding ?? raw
            let merged = mergeParams(base: params, extra: URL(string: decoded)?.queryParameters ?? [:])
            return makeRequest(
                originalURL: resolved,
                route: .web(url: decoded),
                params: merged,
                presentation: presentation,
                animated: animated,
                analyticsBizParams: analyticsBizParams
            )

        case "safari":
            guard let raw = params["url"] else {
                return makeRequest(
                    originalURL: resolved,
                    route: .external(url: resolved),
                    params: params,
                    presentation: presentation,
                    animated: animated,
                    analyticsBizParams: analyticsBizParams
                )
            }
            let decoded = raw.urlQueryDecoding ?? raw
            return makeRequest(
                originalURL: resolved,
                route: .safari(url: decoded),
                params: params,
                presentation: presentation,
                animated: animated,
                analyticsBizParams: analyticsBizParams
            )

        case "app":
            guard let raw = params["url"] else {
                return makeRequest(
                    originalURL: resolved,
                    route: .external(url: resolved),
                    params: params,
                    presentation: presentation,
                    animated: animated,
                    analyticsBizParams: analyticsBizParams
                )
            }
            let decoded = raw.urlQueryDecoding ?? raw
            return makeRequest(
                originalURL: resolved,
                route: .external(url: decoded),
                params: params,
                presentation: presentation,
                animated: animated,
                analyticsBizParams: analyticsBizParams
            )

        default:
            return makeRequest(
                originalURL: resolved,
                route: .external(url: resolved),
                params: params,
                presentation: presentation,
                animated: animated,
                analyticsBizParams: analyticsBizParams
            )
        }
    }

    /**
     *  构建统一请求对象，避免重复初始化代码。
     *
     *  @param originalURL 原始 URL 字符串。
     *  @param route 路由类型。
     *  @param params 路由参数。
     *  @param presentation 展示方式。
     *  @param animated 是否开启动画。
     *  @param analyticsBizParams 业务埋点参数。
     *  @return 标准化后的路由请求对象。
     */
    func makeRequest(
        originalURL: String,
        route: JoyRoute,
        params: [String: String],
        presentation: RouterPresentation,
        animated: Bool,
        analyticsBizParams: [String: String]
    ) -> JoyRouteRequest {
        JoyRouteRequest(
            originalURL: originalURL,
            route: route,
            params: params,
            analyticsBizParams: analyticsBizParams,
            presentation: presentation,
            animated: animated
        )
    }

    /**
     *  合并两个参数字典，`extra` 覆盖 `base`。
     *
     *  @param base 基础参数。
     *  @param extra 需要覆盖的参数。
     *  @return 合并后的参数字典。
     */
    func mergeParams(base: [String: String]?, extra: [String: String]) -> [String: String] {
        var merged = base ?? [:]
        for (k, v) in extra {
            merged[k] = v
        }
        return merged
    }

    /**
     *  对 URL 的 Scheme 进行业务归类。
     *
     *  @param url 需要分类的 URL。
     *  @return 归类结果：web/app/none/other。
     */
    func classifyScheme(of url: URL) -> JoyRouterSchemeKind {
        guard let raw = url.scheme?.lowercased() else {
            return .none
        }
        if config.webSchemes.contains(raw) {
            return .web
        }
        if config.appSchemes.contains(raw) {
            return .app
        }
        return .other
    }

    /**
     *  处理 URL 解析失败场景的请求构建。
     *
     *  @param resolved 原始 URL 字符串。
     *  @param presentation 路由展示方式。
     *  @param animated 是否开启动画。
     *  @param analyticsBizParams 业务埋点参数。
     *  @return 标准化后的路由请求对象。
     */
    func buildInvalidURLRequest(
        resolved: String,
        presentation: RouterPresentation,
        animated: Bool,
        analyticsBizParams: [String: String]
    ) -> JoyRouteRequest {
        // 非标准 URL 但可能是 native 短链（如 profile）。
        if let scene = NativeRoute(rawValue: resolved) {
            return makeRequest(
                originalURL: resolved,
                route: .native(page: scene),
                params: [:],
                presentation: presentation,
                animated: animated,
                analyticsBizParams: analyticsBizParams
            )
        }
        return makeRequest(
            originalURL: resolved,
            route: .external(url: resolved),
            params: [:],
            presentation: presentation,
            animated: animated,
            analyticsBizParams: analyticsBizParams
        )
    }

    /**
     *  处理无 Scheme 场景（短链路 path）。
     *
     *  @param url 已解析 URL。
     *  @param resolved 原始 URL 字符串。
     *  @param presentation 路由展示方式。
     *  @param animated 是否开启动画。
     *  @param analyticsBizParams 业务埋点参数。
     *  @return 标准化后的路由请求对象。
     */
    func buildNoSchemeRequest(
        url: URL,
        resolved: String,
        presentation: RouterPresentation,
        animated: Bool,
        analyticsBizParams: [String: String]
    ) -> JoyRouteRequest {
        let params = url.queryParameters ?? [:]
        let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))

        // path 对应 NativeRoute 时走原生页面。
        if let scene = NativeRoute(rawValue: path) {
            return makeRequest(
                originalURL: resolved,
                route: .native(page: scene),
                params: params,
                presentation: presentation,
                animated: animated,
                analyticsBizParams: analyticsBizParams
            )
        }

        // 其他 path 一律按外链处理。
        return makeRequest(
            originalURL: resolved,
            route: .external(url: resolved),
            params: params,
            presentation: presentation,
            animated: animated,
            analyticsBizParams: analyticsBizParams
        )
    }
}

/**
 *  URL Scheme 归类结果。
 */
enum JoyRouterSchemeKind {
    case web
    case app
    case none
    case other
}
