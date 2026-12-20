import Foundation
import Combine
import CoreImage.CIFilterBuiltins
import UIKit

@MainActor
final class CouponStore: ObservableObject {
    @Published var qrPayload = ""
    @Published var phone = ""
    @Published var smsCode = ""
    @Published var resultCode = ""
    @Published var resultPayload = ""
    @Published var resultMessage = ""
    @Published var isShowingScanner = false
    @Published var isShowingWebFlow = false
    @Published var isShowingResult = false

    // 仅用于生成二维码和本地展示；不保存 Cookie、短信验证码或会话 Token。
    func updatePayload(_ text: String) {
        qrPayload = text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func codeFromPayload() -> String? {
        let parts = qrPayload.split(separator: ",", omittingEmptySubsequences: false)
        guard parts.count >= 2 else { return nil }
        let code = String(parts[1]).trimmingCharacters(in: .whitespacesAndNewlines)
        return code.isEmpty ? nil : code
    }

    func showResult(code: String, payload: String? = nil, message: String) {
        resultCode = code
        resultPayload = payload ?? qrPayload
        resultMessage = message
        isShowingResult = true
    }

    func qrImage(for value: String, scale: CGFloat = 10) -> UIImage? {
        guard let data = value.data(using: .utf8) else { return nil }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = data
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let transformed = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        return UIImage(ciImage: transformed)
    }
}
