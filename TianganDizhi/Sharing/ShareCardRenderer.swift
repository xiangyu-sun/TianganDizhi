//
//  ShareCardRenderer.swift
//  TianganDizhi
//
//  Draws a ``ShareCard`` into a PNG with `ImageRenderer`, and makes it shareable.
//

import ChineseAstrologyCalendar
import CoreGraphics
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

// MARK: - ShareCardRenderer

enum ShareCardRenderer {

  /// The card as a bitmap: 1080 x 1350 pixels at the default scale.
  @MainActor
  static func cgImage(for card: ShareCard, scale: CGFloat = ShareCardMetrics.scale) -> CGImage? {
    let renderer = ImageRenderer(content: ShareCardView(card: card))
    renderer.proposedSize = ProposedViewSize(ShareCardMetrics.size)
    renderer.scale = scale
    renderer.isOpaque = true
    return renderer.cgImage
  }

  /// The card as PNG data, or `nil` if it could not be drawn.
  @MainActor
  static func pngData(for card: ShareCard, scale: CGFloat = ShareCardMetrics.scale) -> Data? {
    guard let image = cgImage(for: card, scale: scale) else { return nil }
    let data = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return nil }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { return nil }
    return data as Data
  }

  /// A small version of the card for the share sheet's preview.
  @MainActor
  static func thumbnail(for card: ShareCard) -> Image? {
    guard let image = cgImage(for: card, scale: 0.5) else { return nil }
    return Image(decorative: image, scale: 1)
  }
}

// MARK: - ShareCardImage

/// A card as something `ShareLink` can send: its PNG, drawn when the person picks
/// where to share it, so the card is as fresh as the share.
struct ShareCardImage: Transferable, Sendable {
  let card: ShareCard

  enum RenderError: Error {
    case failed
  }

  static var transferRepresentation: some TransferRepresentation {
    DataRepresentation(exportedContentType: .png) { item in
      let data = await MainActor.run { ShareCardRenderer.pngData(for: item.card) }
      guard let data else { throw RenderError.failed }
      return data
    }
    .suggestedFileName("TianganDizhi.png")
  }
}

// MARK: - ShareCardLink

/// A `ShareLink` that shares `card` as a picture. The link's text carries the app's
/// name and App Store address.
struct ShareCardLink<Content: View>: View {
  let card: ShareCard
  /// Draw a thumbnail for the share sheet's preview. Off for long lists, where it would
  /// draw a card per row; the preview then shows `previewImage`.
  var showsThumbnail = true
  var previewImage = Image(systemName: "square.and.arrow.up")
  @ViewBuilder var label: Content

  @State private var thumbnail: Image?

  var body: some View {
    ShareLink(
      item: ShareCardImage(card: card),
      subject: Text(verbatim: card.title),
      message: Text(verbatim: card.message),
      preview: SharePreview(card.title, image: thumbnail ?? previewImage))
    {
      label
    }
    .task(id: card) {
      guard showsThumbnail else { return }
      thumbnail = ShareCardRenderer.thumbnail(for: card)
    }
  }
}

extension ShareCardLink where Content == Label<Text, Image> {
  /// The standard "分享圖片" button with the share icon.
  init(card: ShareCard, language: DisplayLanguage, showsThumbnail: Bool = true, previewImage: Image = Image(systemName: "square.and.arrow.up")) {
    self.init(card: card, showsThumbnail: showsThumbnail, previewImage: previewImage) {
      Label {
        Text(String(localized: "分享圖片", bundle: language.localizationBundle))
      } icon: {
        Image(systemName: "square.and.arrow.up")
      }
    }
  }
}

// MARK: - ShareCardToolbarItem

/// The toolbar's share button for a screen whose card may not be available.
struct ShareCardToolbarItem: ToolbarContent {
  let card: ShareCard?
  let language: DisplayLanguage

  var body: some ToolbarContent {
    ToolbarItem(placement: .primaryAction) {
      if let card {
        ShareCardLink(card: card, language: language)
          .labelStyle(.iconOnly)
      }
    }
  }
}

// MARK: - AccentProminentButtonStyle

/// A filled button in the accent colour whose label stays readable. The app's accent colour
/// is the system label colour (near black in light mode, white in dark mode), so the system's
/// `.borderedProminent`, which always draws a white label, showed white on white in dark mode.
struct AccentProminentButtonStyle: ButtonStyle {
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.controlSize) private var controlSize
  @Environment(\.isEnabled) private var isEnabled

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .fontWeight(.semibold)
      .foregroundStyle(colorScheme == .dark ? Color.black : Color.white)
      .padding(.horizontal, horizontalPadding)
      .padding(.vertical, verticalPadding)
      .background(Color.accentColor.opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.3), in: Capsule())
      .contentShape(Capsule())
  }

  private var horizontalPadding: CGFloat {
    switch controlSize {
    case .mini, .small: 12
    case .large, .extraLarge: 24
    default: 16
    }
  }

  private var verticalPadding: CGFloat {
    switch controlSize {
    case .mini, .small: 5
    case .large, .extraLarge: 12
    default: 8
    }
  }
}

extension ButtonStyle where Self == AccentProminentButtonStyle {
  static var accentProminent: AccentProminentButtonStyle { AccentProminentButtonStyle() }
}
