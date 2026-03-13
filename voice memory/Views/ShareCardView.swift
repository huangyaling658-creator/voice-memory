import SwiftUI
import CoreImage.CIFilterBuiltins

struct ShareCardView: View {
    let text: String
    let tags: [String]
    let date: String
    @Environment(\.dismiss) private var dismiss
    @State private var cardImage: UIImage?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    cardContent
                        .background(
                            GeometryReader { _ in
                                Color.clear
                                    .onAppear { renderCard() }
                            }
                        )

                    if cardImage != nil {
                        Button {
                            shareImage()
                        } label: {
                            HStack {
                                Image(systemName: "square.and.arrow.up")
                                Text("分享卡片")
                            }
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(red: 0.4, green: 0.3, blue: 0.9), Color(red: 0.6, green: 0.4, blue: 1.0)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                        }
                        .padding(.horizontal, 24)
                    }
                }
                .padding(.vertical, 20)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("分享卡片")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    // MARK: - Card Content

    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            LinearGradient(
                colors: [Color(red: 0.35, green: 0.25, blue: 0.85), Color(red: 0.55, green: 0.35, blue: 0.95)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(height: 6)

            VStack(alignment: .leading, spacing: 18) {
                Text(text)
                    .font(.system(size: 16, weight: .regular, design: .rounded))
                    .lineSpacing(8)
                    .foregroundStyle(.primary)

                if !tags.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(tags, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundStyle(Color(red: 0.4, green: 0.3, blue: 0.9))
                        }
                    }
                }

                Divider()

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Image(systemName: "waveform.circle.fill")
                                .font(.title2)
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [Color(red: 0.4, green: 0.3, blue: 0.9), Color(red: 0.6, green: 0.4, blue: 1.0)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                            Text("Voice Memory")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(red: 0.4, green: 0.3, blue: 0.9))
                        }

                        Text(date)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }

                    Spacer()

                    qrCodeView
                }
            }
            .padding(20)
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.08), radius: 16, y: 6)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 24)
    }

    private var qrCodeView: some View {
        Image(uiImage: generateQRCode(from: "https://apps.apple.com"))
            .interpolation(.none)
            .resizable()
            .scaledToFit()
            .frame(width: 56, height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    // MARK: - QR Code

    @MainActor
    private func generateQRCode(from string: String) -> UIImage {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"

        guard let outputImage = filter.outputImage else {
            return UIImage(systemName: "qrcode")!
        }

        let scale = 256 / outputImage.extent.width
        let scaledImage = outputImage.transformed(by: CGAffineTransform(scaleX: scale, y: scale))

        guard let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) else {
            return UIImage(systemName: "qrcode")!
        }

        return UIImage(cgImage: cgImage)
    }

    // MARK: - Render & Share

    @MainActor
    private func renderCard() {
        let renderer = ImageRenderer(content: cardContent.frame(width: 350))
        renderer.scale = 3.0
        cardImage = renderer.uiImage
    }

    @MainActor
    private func shareImage() {
        let renderer = ImageRenderer(content: cardContent.frame(width: 350))
        renderer.scale = 3.0
        guard let image = renderer.uiImage else { return }

        let activityVC = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = windowScene.windows.first?.rootViewController {
            var presented = rootVC
            while let next = presented.presentedViewController {
                presented = next
            }
            activityVC.popoverPresentationController?.sourceView = presented.view
            presented.present(activityVC, animated: true)
        }
    }
}
