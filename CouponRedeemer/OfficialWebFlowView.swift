import SwiftUI
import WebKit

struct OfficialWebFlowView: View {
    let phone: String
    let startPayload: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            OfficialWebView(phone: phone, startPayload: startPayload)
                .navigationTitle("官方领取页面")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("关闭") { dismiss() }
                    }
                }
        }
    }
}

struct OfficialWebView: UIViewRepresentable {
    let phone: String
    let startPayload: String

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = true
        // 不能在没有用户当前会话的情况下拼接/回放认证参数。
        // 如果二维码本身是华住官方 HTTPS 链接，则打开该链接；
        // 其他载荷只作为本地参考，不拼接或回放任何认证参数。
        let candidate = URL(string: startPayload.trimmingCharacters(in: .whitespacesAndNewlines))
        let host = candidate?.host?.lowercased() ?? ""
        let isOfficialHTTPS = candidate?.scheme?.lowercased() == "https" &&
            (host == "huazhu.com" || host.hasSuffix(".huazhu.com"))
        let url = isOfficialHTTPS ? candidate : URL(string: "https://hweb.huazhu.com/")
        if let url { web.load(URLRequest(url: url)) }
        return web
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        private let allowedHosts = ["huazhu.com", "campaign.huazhu.com", "newactivity.huazhu.com", "hweb.huazhu.com"]
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let host = navigationAction.request.url?.host?.lowercased() else {
                decisionHandler(.cancel); return
            }
            let allowed = allowedHosts.contains { host == $0 || host.hasSuffix("." + $0) }
            decisionHandler(allowed ? .allow : .cancel)
        }
    }
}
