import SwiftUI
import CoreImage.CIFilterBuiltins

struct DailySummaryView: View {
    let summary: String
    @Environment(\.dismiss) private var dismiss
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    summaryCard

                    HStack(spacing: 12) {
                        Button {
                            UIPasteboard.general.string = summary
                            copied = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                copied = false
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                                Text(copied ? "已复制" : "复制文字")
                            }
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundStyle(copied ? .green : Color(red: 0.4, green: 0.3, blue: 0.9))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(copied ? Color.green.opacity(0.1) : Color(red: 0.4, green: 0.3, blue: 0.9).opacity(0.1))
                            )
                        }
                        .animation(.easeInOut(duration: 0.2), value: copied)

                        Button {
                            shareSummaryCard()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "square.and.arrow.up")
                                Text("分享卡片")
                            }
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(red: 0.4, green: 0.3, blue: 0.9), Color(red: 0.6, green: 0.4, blue: 1.0)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.vertical, 16)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("今日总结")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    // MARK: - Summary Card

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            LinearGradient(
                colors: [Color(red: 0.35, green: 0.25, blue: 0.85), Color(red: 0.55, green: 0.35, blue: 0.95)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(height: 5)

            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    Image(systemName: "brain.head.profile")
                        .font(.title3)
                        .foregroundStyle(Color(red: 0.4, green: 0.3, blue: 0.9))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("今日思考总结")
                            .font(.headline)
                        Text(todayDateString)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Divider()

                Text(summary)
                    .font(.body)
                    .lineSpacing(6)
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)

                Divider()

                HStack(spacing: 6) {
                    Image(systemName: "waveform.circle.fill")
                        .font(.title3)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color(red: 0.4, green: 0.3, blue: 0.9), Color(red: 0.6, green: 0.4, blue: 1.0)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Text("Voice Memory")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 0.4, green: 0.3, blue: 0.9))
                    Spacer()
                    Image(uiImage: generateQRCode(from: "https://apps.apple.com"))
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }
            .padding(18)
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 20)
    }

    // MARK: - Helpers

    private var todayDateString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日 EEEE"
        return formatter.string(from: Date())
    }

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

    @MainActor
    private func shareSummaryCard() {
        let cardView = summaryCard.frame(width: 350)
        let renderer = ImageRenderer(content: cardView)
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
