import SwiftUI
import UIKit

/// 카드 그림을 `ImageRenderer` 로 만들어 미리 보고, 사진에 저장하거나 공유하는 시트.
/// 꽃다발 카드(1080 × 1350)와 올해의 뿌듯 카드(1080 × 1920)가 함께 쓴다.
struct ShareImageSheet<Card: View>: View {
    /// 시트 제목
    let title: String
    /// 공유 미리보기 제목
    let shareTitle: String
    /// 미리보기 그림의 화면 읽기 설명
    let imageDescription: String
    /// DEBUG 자동 테스트가 그림 파일로 남길 때 쓰는 이름
    let exportName: String
    /// 카드 크기 (pt). 3배로 그린다.
    let cardSize: CGSize
    let card: Card

    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var saveMessage: String?
    @State private var saver = PhotoSaver()

    init(
        title: String,
        shareTitle: String,
        imageDescription: String,
        exportName: String,
        cardSize: CGSize,
        @ViewBuilder card: () -> Card
    ) {
        self.title = title
        self.shareTitle = shareTitle
        self.imageDescription = imageDescription
        self.exportName = exportName
        self.cardSize = cardSize
        self.card = card()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: TCSpacing.md) {
                    preview

                    if let image {
                        let picture = Image(uiImage: image)
                        ShareLink(item: picture, preview: SharePreview(shareTitle, image: picture)) {
                            Label("공유하기", systemImage: "square.and.arrow.up")
                        }
                        .buttonStyle(TCPrimaryButtonStyle())
                        .accessibilityHint("카카오톡 등 다른 앱으로 보내거나 이미지를 저장해요")
                        .accessibilityIdentifier("share.link")

                        Button {
                            saver.save(image) { error in
                                saveMessage = error == nil
                                    ? String(localized: "사진 앱에 저장했어요.", bundle: .l10n, locale: L10n.locale)
                                    : String(localized: "사진에 저장하지 못했어요. 설정 앱에서 사진 접근을 허용해 주세요.", bundle: .l10n, locale: L10n.locale)
                            }
                        } label: {
                            Label("사진에 저장", systemImage: "photo.on.rectangle")
                                .font(TCFont.headline)
                                .foregroundStyle(TCColor.accent)
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(
                                    RoundedRectangle(cornerRadius: TCRadius.button, style: .continuous)
                                        .stroke(TCColor.accentBorder, lineWidth: 1.5)
                                )
                        }
                        .accessibilityIdentifier("share.save")

                        if let saveMessage {
                            Text(saveMessage)
                                .font(TCFont.caption)
                                .foregroundStyle(TCColor.inkSecondary)
                                .accessibilityIdentifier("share.saveMessage")
                        }
                    }
                }
                .padding(TCSpacing.screenHorizontal)
            }
            .tcScreenBackground()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                        .accessibilityIdentifier("share.close")
                }
            }
        }
        .task { @MainActor in render() }
    }

    @ViewBuilder
    private var preview: some View {
        if let image {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 460)
                .clipShape(RoundedRectangle(cornerRadius: TCRadius.card, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: TCRadius.card, style: .continuous)
                        .stroke(TCColor.divider, lineWidth: 1)
                )
                .shadow(color: TCColor.shadow, radius: 12, x: 0, y: 4)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(imageDescription)
                // 숫자에 천 단위 쉼표가 붙지 않도록 String 으로 만든다 (LocalizedStringKey 보간은 "1,080" 이 된다)
                .accessibilityValue(Self.imageSizeDescription(image))
                .accessibilityIdentifier("share.preview")
        } else {
            ProgressView("카드를 만들고 있어요")
                .font(TCFont.caption)
                .frame(maxWidth: .infinity, minHeight: 300)
        }
    }

    @MainActor
    /// "1080 × 1920 그림". 숫자에 천 단위 쉼표가 붙지 않도록 String 으로 넣는다.
    static func imageSizeDescription(_ image: UIImage) -> String {
        let width = String(Int(image.size.width * image.scale))
        let height = String(Int(image.size.height * image.scale))
        return String(localized: "\(width) × \(height) 그림", bundle: .l10n, locale: L10n.locale)
    }

    private func render() {
        guard image == nil else { return }
        let renderer = ImageRenderer(
            content: card
                .frame(width: cardSize.width, height: cardSize.height)
                .environment(\.dynamicTypeSize, .large)
                .environment(\.locale, L10n.locale)
        )
        renderer.scale = 3
        renderer.isOpaque = true
        image = renderer.uiImage
        #if DEBUG
        if let image { DebugExport.write(image, name: exportName) }
        #endif
    }
}

/// `UIImageWriteToSavedPhotosAlbum` 결과를 받는 도우미 (사진 추가 권한만 쓴다)
final class PhotoSaver: NSObject {
    private var completion: ((Error?) -> Void)?

    func save(_ image: UIImage, completion: @escaping (Error?) -> Void) {
        self.completion = completion
        UIImageWriteToSavedPhotosAlbum(image, self, #selector(finished(_:didFinishSavingWithError:contextInfo:)), nil)
    }

    @objc private func finished(_ image: UIImage, didFinishSavingWithError error: Error?, contextInfo: UnsafeRawPointer?) {
        let completion = self.completion
        self.completion = nil
        DispatchQueue.main.async { completion?(error) }
    }
}

#if DEBUG
/// 자동 사용 테스트가 실행 환경 변수 `PPUDUT_EXPORT_DIR` 로 폴더를 주면, 만든 카드 그림을 PNG 로 남긴다.
/// (GitHub Actions 가 screenshots 브랜치에 함께 올린다. 일반 실행에서는 아무것도 하지 않는다.)
enum DebugExport {
    static var directory: URL? {
        guard let path = ProcessInfo.processInfo.environment["PPUDUT_EXPORT_DIR"], !path.isEmpty else { return nil }
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    @discardableResult
    static func write(_ image: UIImage, name: String) -> Bool {
        guard let directory, let data = image.pngData() else { return false }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: directory.appendingPathComponent("\(name).png"))
            print("EXPORT \(name).png \(Int(image.size.width * image.scale))x\(Int(image.size.height * image.scale))")
            return true
        } catch {
            print("EXPORT FAIL \(name): \(error)")
            return false
        }
    }
}
#endif
