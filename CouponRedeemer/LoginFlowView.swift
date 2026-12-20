import SwiftUI
import SafariServices
import UIKit

/// 华住官方动态密码登录页。
/// 使用系统 Safari 容器而不是 WKWebView，避免华住登录页的风控脚本在内嵌 WebView 中白屏。
struct LoginFlowView: View {
    let phone: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("手机号已准备")
                            .font(.subheadline.weight(.semibold))
                        Text("登录页中点击输入框后可直接粘贴")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("复制手机号") {
                        UIPasteboard.general.string = phone
                    }
                    .font(.subheadline)
                }
                .padding(.horizontal)
                .padding(.vertical, 10)
                .background(Color(.secondarySystemBackground))

                if let url = Self.loginURL() {
                    SafariLoginView(url: url)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                        Text("登录地址无效")
                    }
                    .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("华住官方登录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private static func loginURL() -> URL? {
        let redirect = "https://m.huazhu.com/Home/Index?forh5=login&ssoback=1"
        var components = URLComponents()
        components.scheme = "https"
        components.host = "mpassport.huazhu.com"
        components.path = "/Account/Login"
        components.queryItems = [URLQueryItem(name: "redirectUrl", value: redirect)]
        return components.url
    }
}

/// SFSafariViewController 使用系统 Safari 的网络栈，兼容华住登录页的 Cookie、跳转和风控脚本。
struct SafariLoginView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.dismissButtonStyle = .close
        controller.preferredControlTintColor = .systemBlue
        return controller
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
