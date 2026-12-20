import SwiftUI
import WebKit

/// 华住官方动态密码登录页。
/// 用户在官方页面点击“获取短信验证码”并完成极验；本应用不代发短信、不读取验证码。
struct LoginFlowView: View {
    let phone: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            LoginWebView(phone: phone)
                .navigationTitle("华住官方登录")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("关闭") { dismiss() }
                    }
                }
        }
    }
}

struct LoginWebView: UIViewRepresentable {
    let phone: String

    func makeCoordinator() -> Coordinator { Coordinator(phone: phone) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        context.coordinator.webView = webView

        let redirect = "https://m.huazhu.com/Home/Index?forh5=login&ssoback=1"
        var components = URLComponents()
        components.scheme = "https"
        components.host = "mpassport.huazhu.com"
        components.path = "/Account/Login"
        components.queryItems = [URLQueryItem(name: "redirectUrl", value: redirect)]
        if let url = components.url {
            webView.load(URLRequest(url: url))
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        let phone: String
        weak var webView: WKWebView?
        private let allowedHosts = [
            "huazhu.com", "hworld.com", "mpassport.huazhu.com",
            "m.huazhu.com", "m.hworld.com", "campaign.huazhu.com",
            "static.geetest.com", "api.geetest.com", "api.geevisit.com",
            "static.tongdun.net", "static.trustdecision.com"
        ]

        init(phone: String) { self.phone = phone }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // 仅填写手机号，不点击获取验证码；点击和风控验证由用户完成。
            let escaped = phone
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "'", with: "\\'")
            let js = """
            (() => {
              const input = document.querySelector('#userName2');
              if (input) {
                input.value = '\(escaped)';
                input.dispatchEvent(new Event('input', {bubbles:true}));
                input.dispatchEvent(new Event('change', {bubbles:true}));
              }
              const tab = document.querySelector('#tab-2');
              if (tab && !tab.checked) tab.click();
              return !!input;
            })();
            """
            webView.evaluateJavaScript(js)
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.request.url,
                  url.scheme?.lowercased() == "https",
                  let host = url.host?.lowercased() else {
                decisionHandler(.cancel)
                return
            }
            let allowed = allowedHosts.contains { host == $0 || host.hasSuffix("." + $0) }
            decisionHandler(allowed ? .allow : .cancel)
        }
    }
}
