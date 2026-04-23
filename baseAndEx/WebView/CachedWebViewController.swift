//
//  CachedWebViewController.swift
//  baseAndEx
//
//  Created by wb-zhaozhihui on 2026/3/13.
//


import WebKit

final class CachedWebViewController: UIViewController, WKNavigationDelegate {
    private let webView = WKWebView(frame: .zero)
    private let cacheStore = HeaderCacheStore()

    override func viewDidLoad() {
        super.viewDidLoad()
        webView.navigationDelegate = self
        view.addSubview(webView)
        webView.frame = view.bounds
    }

    func load(_ url: URL) {
        var request = URLRequest(url: url, cachePolicy: .useProtocolCachePolicy)

        // 复用上次响应头
        if let lastModified = cacheStore.lastModified(for: url) {
            request.setValue(lastModified, forHTTPHeaderField: "If-Modified-Since")
        }
        if let etag = cacheStore.etag(for: url) {
            request.setValue(etag, forHTTPHeaderField: "If-None-Match")
        }

        webView.load(request)
    }

    // 读取响应头并保存
    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if let http = navigationResponse.response as? HTTPURLResponse,
           let url = http.url {
            let headers = http.allHeaderFields
            if let etag = headers["ETag"] as? String {
                cacheStore.saveETag(etag, for: url)
            }
            if let lastModified = headers["Last-Modified"] as? String {
                cacheStore.saveLastModified(lastModified, for: url)
            }
        }
        decisionHandler(.allow)
    }
}

final class HeaderCacheStore {
    private let etagKey = "wk_etag_"
    private let lmKey = "wk_lm_"

    func saveETag(_ value: String, for url: URL) {
        UserDefaults.standard.set(value, forKey: etagKey + url.absoluteString)
    }

    func saveLastModified(_ value: String, for url: URL) {
        UserDefaults.standard.set(value, forKey: lmKey + url.absoluteString)
    }

    func etag(for url: URL) -> String? {
        UserDefaults.standard.string(forKey: etagKey + url.absoluteString)
    }

    func lastModified(for url: URL) -> String? {
        UserDefaults.standard.string(forKey: lmKey + url.absoluteString)
    }
}
