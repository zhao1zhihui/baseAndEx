import UIKit

/**
 *  示例：认证拦截器（作为锚点，演示 before/after 插入）。
 */
final class DemoAuthInterceptor: RouterUnifiedInterceptor {
    let id: String = "auth"
    let key: RouterInterceptorKey = .login
    let executionType: RouterInterceptorExecutionType = .async

    /**
     *  跳转前认证检查。
     *
     *  @param request 路由请求。
     *  @param from 来源控制器。
     *  @return 当前示例直接放行。
     */
    func willOpen(_ request: JoyRouteRequest, from: UIViewController) async -> RouterInterceptorDecision {
        .allow
    }

    /**
     *  跳转后回调。
     *
     *  @param request 路由请求。
     *  @param result 跳转结果。
     */
    func didOpen(_ request: JoyRouteRequest, result: RouterResult) async {}
}

/**
 *  示例：登录页埋点拦截器。
 */
final class LoginPageTrackInterceptor: RouterUnifiedInterceptor {
    let id: String = "loginTrack"
    let key: RouterInterceptorKey = .analytics
    let executionType: RouterInterceptorExecutionType = .async

    /**
     *  跳转前上报登录入口事件。
     *
     *  @param request 路由请求。
     *  @param from 来源控制器。
     *  @return 允许继续执行后续拦截器和跳转。
     */
    func willOpen(_ request: JoyRouteRequest, from: UIViewController) async -> RouterInterceptorDecision {
        print("[JoyRouter][DemoTrack] login-route enter url=\(request.originalURL)")
        return .allow
    }

    /**
     *  跳转后上报结果事件。
     *
     *  @param request 路由请求。
     *  @param result 跳转结果。
     */
    func didOpen(_ request: JoyRouteRequest, result: RouterResult) async {
        print("[JoyRouter][DemoTrack] login-route finish result=\(result)")
    }
}

extension JoyRouter {
    /**
     *  安装“登录页专属拦截器插入”示例。
     *
     *  @discussion
     *  - 全局先加 `DemoAuthInterceptor`，其 id 为 `auth`。
     *  - 命中 `joycredit://native?page=userDetail` 时，把 `LoginPageTrackInterceptor`
     *    插到 `auth` 之前执行，演示“任意位置插入”能力。
     */
    func installPolicyDemo() {
        // 先添加一个全局认证拦截器（作为锚点）。
        addInterceptor(DemoAuthInterceptor())

        // 再添加路由策略：命中后将 loginTrack 插到 auth 前面。
        let policy = RouterInterceptorPolicy(
            matcher: RouterRouteMatcher(
                schemes: ["joycredit"],
                hosts: ["native"],
                nativePages: [.userDetail],
                routeKinds: [.native]
            ),
            skipInterceptorIDs: [],
            insertRules: [
                RouterInterceptorInsertRule(
                    interceptor: LoginPageTrackInterceptor(),
                    position: .before("auth")
                )
            ]
        )
        addInterceptorPolicy(policy)
    }
}
