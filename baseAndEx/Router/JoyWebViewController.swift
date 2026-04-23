import UIKit

/**
 *  路由 Web 页面示例控制器。
 *
 *  @discussion
 *  当前为占位实现，用于验证 web 路由参数传递与页面落地流程。
 */
final class JoyWebViewController: BaseViewController {
    private let url: URL
    private let params: [String: String]

    /**
     *  初始化 Web 容器。
     *
     *  @param url 需要展示的 URL。
     *  @param params 额外参数（用于调试显示或注入逻辑）。
     */
    init(url: URL, params: [String: String] = [:]) {
        self.url = url
        self.params = params
        super.init(nibName: nil, bundle: nil)
    }

    /**
     *  XIB/Storyboard 初始化入口（当前不支持）。
     *
     *  @param coder 解码器对象。
     */
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /**
     *  构建页面视图。
     */
    override func setupViews() {
        title = "Web"

        let label = UILabel()
        label.textAlignment = .center
        label.numberOfLines = 0
        label.text = url.absoluteString + "\\n\\nparams: " + params.description

        view.addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            label.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 16),
            label.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -16)
        ])
    }
}
