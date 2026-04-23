import UIKit

extension JoyRouter {
    /**
     *  执行最终路由分发。
     *
     *  @param request 标准化路由请求。
     *  @param from 来源控制器。
     *  @return 路由执行结果。
     */
    func performOpen(_ request: JoyRouteRequest, from: UIViewController) -> RouterResult {
        if !Thread.isMainThread {
            return runOnMainSync { self.performOpenOnMain(request, from: from) }
        }
        return performOpenOnMain(request, from: from)
    }

    /**
     *  在主线程执行最终路由分发。
     *
     *  @param request 标准化路由请求。
     *  @param from 来源控制器。
     *  @return 路由执行结果。
     */
    func performOpenOnMain(_ request: JoyRouteRequest, from: UIViewController) -> RouterResult {
        switch request.route {
        case .native(let page):
            guard let vc = page.buildViewController(params: request.params) else { return .invalid }
            applyParamsIfNeeded(vc, params: request.params)
            return open(vc, from: from, presentation: request.presentation, animated: request.animated)

        case .web(let url):
            guard let target = URL(string: url) else { return .failed(.invalidURL(url)) }
            if config.openWebInSafariByDefault {
                return openExternal(url: target)
            }
            let webVC = JoyWebViewController(url: target, params: request.params)
            applyParamsIfNeeded(webVC, params: request.params)
            return open(webVC, from: from, presentation: request.presentation, animated: request.animated)

        case .safari(let url):
            guard let target = URL(string: url) else { return .failed(.invalidURL(url)) }
            return openExternal(url: target)

        case .external(let url):
            guard let target = URL(string: url) else { return .failed(.invalidURL(url)) }
            return openExternal(url: target)
        }
    }

    /**
     *  根据 VC 能力自动绑定参数。
     *
     *  @param viewController 目标控制器。
     *  @param params 路由参数。
     */
    func applyParamsIfNeeded(_ viewController: UIViewController, params: [String: String]) {
        if let bindable = viewController as? RouteParamBindable {
            bindable.bind(params: params)
        }
        if let bindable = viewController as? RouteParamModelBindable {
            bindable.bindModel(params: params)
        }
    }

    /**
     *  执行页面跳转（push/present/root）。
     *
     *  @param viewController 目标控制器。
     *  @param from 来源控制器。
     *  @param presentation 展示方式。
     *  @param animated 是否开启动画。
     *  @return 路由执行结果。
     */
    func open(_ viewController: UIViewController, from: UIViewController, presentation: RouterPresentation, animated: Bool) -> RouterResult {
        if !Thread.isMainThread {
            return runOnMainSync { self.openOnMain(viewController, from: from, presentation: presentation, animated: animated) }
        }
        return openOnMain(viewController, from: from, presentation: presentation, animated: animated)
    }

    /**
     *  在主线程执行页面跳转。
     *
     *  @param viewController 目标控制器。
     *  @param from 来源控制器。
     *  @param presentation 展示方式。
     *  @param animated 是否开启动画。
     *  @return 路由执行结果。
     */
    func openOnMain(_ viewController: UIViewController, from: UIViewController, presentation: RouterPresentation, animated: Bool) -> RouterResult {
        switch presentation {
        case .push:
            if let nav = from.navigationController {
                nav.pushViewController(viewController, animated: animated)
            } else {
                // 无导航栈时兜底用 NavigationController 承载。
                let nav = BaseNavigationController(rootViewController: viewController)
                from.present(nav, animated: animated)
            }
            return .handled

        case .present:
            from.present(viewController, animated: animated)
            return .handled

        case .root:
            guard let window = UIApplication.keyWindow else { return .invalid }
            if animated {
                UIView.transition(
                    with: window,
                    duration: 0.25,
                    options: .transitionCrossDissolve,
                    animations: {
                        window.rootViewController = viewController
                    },
                    completion: nil
                )
            } else {
                window.rootViewController = viewController
            }
            return .handled
        }
    }

    /**
     *  跳转到外部 URL（Safari 或其他 App）。
     *
     *  @param url 外部目标 URL。
     *  @return 路由执行结果。
     */
    func openExternal(url: URL) -> RouterResult {
        if !Thread.isMainThread {
            return runOnMainSync { self.openExternalOnMain(url: url) }
        }
        return openExternalOnMain(url: url)
    }

    /**
     *  在主线程执行外部 URL 跳转。
     *
     *  @param url 外部目标 URL。
     *  @return 路由执行结果。
     */
    func openExternalOnMain(url: URL) -> RouterResult {
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            return .handled
        }
        return .failed(.cannotOpenURL(url.absoluteString))
    }

    /**
     *  生成路由埋点上下文。
     *
     *  @param request 路由请求。
     *  @param from 来源控制器。
     *  @return 埋点上下文对象。
     */
    func makeTrackContext(request: JoyRouteRequest, from: UIViewController) -> RouterTrackContext {
        let normalizedRouteParams = normalizeAnalyticsParams(request.params)
        let normalizedBizParams = normalizeAnalyticsParams(request.analyticsBizParams)
        return RouterTrackContext(
            traceID: UUID().uuidString,
            fromPage: String(describing: type(of: from)),
            toPage: routeName(for: request.route),
            originalURL: request.originalURL,
            params: normalizedRouteParams,
            bizExt: normalizedBizParams,
            presentation: request.presentation,
            startAt: Date(),
            endAt: nil,
            result: nil,
            error: nil
        )
    }

    /**
     *  填充埋点结果。
     *
     *  @param context 埋点上下文（inout）。
     *  @param result 路由执行结果。
     */
    func fillTrackResult(_ context: inout RouterTrackContext, result: RouterResult) {
        context.endAt = Date()
        context.result = result
        if case .failed(let err) = result {
            context.error = err
        }
    }

    /**
     *  生成目标页面名称。
     *
     *  @param route 路由类型。
     *  @return 目标页面标识。
     */
    func routeName(for route: JoyRoute) -> String {
        switch route {
        case .native(let page): return "native.\(page.rawValue)"
        case .web: return "web"
        case .safari: return "safari"
        case .external: return "external"
        }
    }

    /**
     *  规范化埋点参数（key/value 统一）。
     *
     *  @param params 原始参数。
     *  @return 规范化后的参数字典。
     */
    func normalizeAnalyticsParams(_ params: [String: String]) -> [String: String] {
        var output: [String: String] = [:]
        for (key, value) in params {
            let normalizedKey = key
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: " ", with: "_")
                .lowercased()
            let normalizedValue = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if normalizedKey.isEmpty { continue }
            output[normalizedKey] = normalizedValue
        }
        return output
    }
}
