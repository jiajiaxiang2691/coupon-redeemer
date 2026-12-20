import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit

/// 独立的系统相册选择器，与摄像头扫描器完全分离。
struct PhotoQRCodePickerView: UIViewControllerRepresentable {
    let onPicked: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPicked: onPicked)
    }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.filter = .images
        configuration.selectionLimit = 1
        configuration.preferredAssetRepresentationMode = .current

        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        private let onPicked: (UIImage?) -> Void

        init(onPicked: @escaping (UIImage?) -> Void) {
            self.onPicked = onPicked
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard let result = results.first else {
                picker.dismiss(animated: true)
                onPicked(nil)
                return
            }

            let provider = result.itemProvider
            let typeIdentifier = UTType.image.identifier
            guard provider.hasItemConformingToTypeIdentifier(typeIdentifier) else {
                picker.dismiss(animated: true)
                onPicked(nil)
                return
            }

            provider.loadDataRepresentation(forTypeIdentifier: typeIdentifier) { [weak self, weak picker] data, _ in
                let image = data.flatMap(UIImage.init(data:))
                DispatchQueue.main.async {
                    picker?.dismiss(animated: true)
                    self?.onPicked(image)
                }
            }
        }
    }
}
