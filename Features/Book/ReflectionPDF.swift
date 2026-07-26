import ArcanaCore
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ReflectionPDFDocument: FileDocument {
  static var readableContentTypes: [UTType] { [.pdf] }
  var data: Data

  init(data: Data) { self.data = data }
  init(configuration: ReadConfiguration) throws {
    data = configuration.file.regularFileContents ?? Data()
  }
  func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
    FileWrapper(regularFileWithContents: data)
  }
}

@MainActor
enum ReflectionPDFBuilder {
  static func make(entries: [ReflectionEntry], seekerName: String) -> Data {
    let page = CGRect(x: 0, y: 0, width: 612, height: 792)
    let contentRect = CGRect(x: 48, y: 112, width: 516, height: 610)
    let renderer = UIGraphicsPDFRenderer(bounds: page)
    return renderer.pdfData { context in
      for entry in entries {
        draw(
          entry: entry, seekerName: seekerName, in: context, page: page, contentRect: contentRect)
      }
    }
  }

  private static func draw(
    entry: ReflectionEntry, seekerName: String, in context: UIGraphicsPDFRendererContext,
    page: CGRect, contentRect: CGRect
  ) {
    let textStorage = NSTextStorage(attributedString: attributedContent(for: entry))
    let layoutManager = NSLayoutManager()
    textStorage.addLayoutManager(layoutManager)
    var pageNumber = 1
    var laidGlyphs = 0

    while laidGlyphs < layoutManager.numberOfGlyphs {
      let container = NSTextContainer(size: contentRect.size)
      container.lineFragmentPadding = 0
      layoutManager.addTextContainer(container)
      let glyphRange = layoutManager.glyphRange(for: container)

      context.beginPage()
      drawPageBackground(page)
      drawHeader(seekerName: seekerName, continuation: pageNumber > 1)
      layoutManager.drawBackground(forGlyphRange: glyphRange, at: contentRect.origin)
      layoutManager.drawGlyphs(forGlyphRange: glyphRange, at: contentRect.origin)
      draw(
        "\(entry.date.formatted(date: .long, time: .shortened))  ·  Page \(pageNumber)",
        at: CGRect(x: 48, y: 746, width: 516, height: 18), size: 9,
        color: UIColor(white: 0.58, alpha: 1))

      pageNumber += 1
      laidGlyphs = NSMaxRange(glyphRange)
      if glyphRange.length == 0 { break }
    }
  }

  private static func attributedContent(for entry: ReflectionEntry) -> NSAttributedString {
    let result = NSMutableAttributedString()
    result.append(
      section(
        entry.cardNames.joined(separator: " · "), size: 25, color: .white, bold: true,
        spacingAfter: 12))
    result.append(
      section(
        entry.date.formatted(date: .long, time: .shortened), size: 11, color: gold, spacingAfter: 28
      ))
    result.append(section("ORACLE READING", size: 10, color: gold, bold: true, spacingAfter: 10))
    result.append(
      section(
        entry.interpretation, size: 13, color: UIColor(white: 0.9, alpha: 1), spacingAfter: 28))
    result.append(section("YOUR NOTES", size: 10, color: gold, bold: true, spacingAfter: 10))
    result.append(
      section(
        entry.notes.isEmpty ? "No personal notes were added." : entry.notes, size: 13,
        color: UIColor(white: 0.86, alpha: 1), spacingAfter: 0))
    return result
  }

  private static func section(
    _ text: String, size: CGFloat, color: UIColor, bold: Bool = false, spacingAfter: CGFloat
  ) -> NSAttributedString {
    let paragraph = NSMutableParagraphStyle()
    paragraph.lineSpacing = 4
    paragraph.paragraphSpacing = spacingAfter
    paragraph.lineBreakMode = .byWordWrapping
    return NSAttributedString(
      string: "\(text)\n",
      attributes: [
        .font: bold
          ? UIFont.systemFont(ofSize: size, weight: .semibold) : UIFont.systemFont(ofSize: size),
        .foregroundColor: color,
        .paragraphStyle: paragraph,
      ])
  }

  private static func drawPageBackground(_ page: CGRect) {
    UIColor(red: 0.035, green: 0.025, blue: 0.06, alpha: 1).setFill()
    UIRectFill(page)
  }

  private static func drawHeader(seekerName: String, continuation: Bool) {
    draw(
      "ARCANA · BOOK OF REFLECTIONS\(continuation ? " · CONTINUED" : "")",
      at: CGRect(x: 48, y: 46, width: 516, height: 30), size: 12, color: gold, bold: true)
    draw(
      seekerName.isEmpty ? "A private reflection" : "A private reflection for \(seekerName)",
      at: CGRect(x: 48, y: 74, width: 516, height: 24), size: 11, color: .lightGray)
  }

  private static let gold = UIColor(red: 0.89, green: 0.72, blue: 0.38, alpha: 1)

  private static func draw(
    _ text: String, at rect: CGRect, size: CGFloat, color: UIColor, bold: Bool = false
  ) {
    let paragraph = NSMutableParagraphStyle()
    paragraph.lineSpacing = 4
    paragraph.lineBreakMode = .byWordWrapping
    let attributes: [NSAttributedString.Key: Any] = [
      .font: bold
        ? UIFont.systemFont(ofSize: size, weight: .semibold) : UIFont.systemFont(ofSize: size),
      .foregroundColor: color,
      .paragraphStyle: paragraph,
    ]
    NSAttributedString(string: text, attributes: attributes).draw(in: rect)
  }
}
