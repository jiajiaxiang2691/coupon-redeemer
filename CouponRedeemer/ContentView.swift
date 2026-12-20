import SwiftUI
import UIKit
import CoreImage

private enum SheetRoute: String, Identifiable {
    case scanner
    case photoPicker
    case login
    case webFlow
    case result

    var id: String { rawValue }
}

struct ContentView: View {
    @EnvironmentObject private var store: CouponStore
    @State private var sheetRoute: SheetRoute?
    @State private var photoMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("本工具只打开华住官方页面完成登录、短信验证码和风控验证，不回放抓包中的 Cookie/Token。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("1. 领取二维码") {
                    TextField("扫描二维码后会自动填入", text: $store.qrPayload, axis: .vertical)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    HStack {
                        Button {
                            sheetRoute = .scanner
                        } label: {
                            Label("扫描二维码", systemImage: "qrcode.viewfinder")
                        }
                        Spacer()
                        Button {
                            sheetRoute = .photoPicker
                        } label: {
                            Label("相册扫码", systemImage: "photo.on.rectangle")
                        }
                        if let code = store.codeFromPayload() {
                            Text("已识别")
                                .foregroundStyle(.green)
                                .font(.caption)
                            Button("复制券码") {
                                UIPasteboard.general.string = code
                            }
                            .font(.caption)
                        }
                    }
                    if let photoMessage {
                        Text(photoMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("2. 手机号和验证码") {
                    TextField("输入华住账号手机号", text: $store.phone)
                        .keyboardType(.phonePad)
                    HStack {
                        TextField("短信验证码", text: $store.smsCode)
                            .keyboardType(.numberPad)
                        Button("获取验证码") {
                            sheetRoute = .login
                        }
                        .disabled(store.phone.filter(\.isNumber).count != 11)
                    }
                    Text("点击“获取验证码”会打开华住官方动态密码登录页，请在官方页面点击获取短信验证码并完成登录。验证码不会发送到本应用服务器。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button {
                        sheetRoute = .webFlow
                    } label: {
                        Label("打开官方领取页面", systemImage: "safari")
                    }
                    .disabled(store.phone.filter(\.isNumber).count < 6)

                    Text("验证码和 Geetest/同盾验证必须在官方页面手动完成。完成后回到本应用粘贴券码，即可生成核销二维码。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("3. 核销码") {
                    Button {
                        guard let code = store.codeFromPayload() else { return }
                        sheetRoute = .result
                        store.showResult(code: code, payload: store.qrPayload, message: "请到店后由餐厅扫码核销。")
                    } label: {
                        Label("生成核销二维码", systemImage: "qrcode")
                    }
                    .disabled(store.codeFromPayload() == nil)
                }
            }
            .navigationTitle("华住优惠券助手")
            .sheet(item: $sheetRoute, onDismiss: {
                sheetRoute = nil
            }) { route in
                switch route {
                case .login:
                    LoginFlowView(phone: store.phone)
                case .photoPicker:
                    PhotoQRCodePickerView { image in
                        if let image, let value = Self.qrValue(from: image) {
                            store.updatePayload(value)
                            photoMessage = "已从相册识别二维码"
                        } else {
                            photoMessage = "这张图里没识别到二维码，换一张试试"
                        }
                        sheetRoute = nil
                    }
                case .scanner:
                    QRScannerView { value in
                        store.updatePayload(value)
                        sheetRoute = nil
                    }
                case .webFlow:
                    OfficialWebFlowView(phone: store.phone, startPayload: store.qrPayload)
                case .result:
                    ResultView()
                        .environmentObject(store)
                }
            }
        }
    }
}

struct ResultView: View {
    @EnvironmentObject private var store: CouponStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Text(store.resultMessage)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                if let image = store.qrImage(for: store.resultPayload.isEmpty ? store.resultCode : store.resultPayload) {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .padding(24)
                }
                Text(store.resultCode)
                    .font(.system(.body, design: .monospaced))
                    .textSelection(.enabled)
                    .multilineTextAlignment(.center)
                HStack {
                    Button("复制核销码") {
                        UIPasteboard.general.string = store.resultCode
                    }
                    ShareLink(item: store.resultCode) {
                        Label("分享", systemImage: "square.and.arrow.up")
                    }
                }
            }
            .padding()
            .navigationTitle("核销信息")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}


extension ContentView {
    static func qrValue(from image: UIImage) -> String? {
        guard let ci = CIImage(image: image) else { return nil }
        let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil,
                                  options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
        let features = detector?.features(in: ci) ?? []
        for f in features {
            if let qr = f as? CIQRCodeFeature, let s = qr.messageString, !s.isEmpty {
                return s
            }
        }
        return nil
    }
}
