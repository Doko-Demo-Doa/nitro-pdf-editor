internal import Foundation
internal import NitroModules
internal import UniformTypeIdentifiers
#if canImport(UIKit)
internal import UIKit
#elseif canImport(AppKit)
internal import AppKit
#endif

#if canImport(UIKit)
@MainActor
private final class PdfPickerDelegate: NSObject, UIDocumentPickerDelegate {
  private var onResult: ((PickedPdf?) -> Void)?

  init(onResult: @escaping (PickedPdf?) -> Void) {
    self.onResult = onResult
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let url = urls.first else {
      complete(nil)
      return
    }
    let accessing = url.startAccessingSecurityScopedResource()
    defer {
      if accessing {
        url.stopAccessingSecurityScopedResource()
      }
    }

    let fileName = url.lastPathComponent.isEmpty ? "document.pdf" : url.lastPathComponent
    let tempDir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
    let destURL = tempDir.appendingPathComponent("picked-\(UUID().uuidString).pdf")

    do {
      if FileManager.default.fileExists(atPath: destURL.path) {
        try FileManager.default.removeItem(at: destURL)
      }
      try FileManager.default.copyItem(at: url, to: destURL)
      let attrs = try FileManager.default.attributesOfItem(atPath: destURL.path)
      let size = (attrs[.size] as? NSNumber)?.doubleValue ?? 0
      complete(PickedPdf(path: destURL.path, name: fileName, sizeBytes: size))
    } catch {
      complete(nil)
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    complete(nil)
  }

  private func complete(_ value: PickedPdf?) {
    let callback = onResult
    onResult = nil
    callback?(value)
  }
}

@MainActor
private func findTopViewController() -> UIViewController? {
  let scenes = UIApplication.shared.connectedScenes
    .compactMap { $0 as? UIWindowScene }
  let keyWindow = scenes
    .flatMap { $0.windows }
    .first { $0.isKeyWindow }
    ?? scenes.flatMap { $0.windows }.first
  var top = keyWindow?.rootViewController
  while let presented = top?.presentedViewController {
    top = presented
  }
  return top
}
#elseif canImport(AppKit)
@MainActor
private final class MacSignatureCanvasView: NSView {
  private var strokes: [[NSPoint]] = []
  private var currentStroke: [NSPoint] = []

  override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    wantsLayer = true
    layer?.backgroundColor = NSColor.white.cgColor
    layer?.cornerRadius = 8
    layer?.borderWidth = 1
    layer?.borderColor = NSColor.separatorColor.cgColor
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  func clear() {
    strokes.removeAll()
    currentStroke.removeAll()
    needsDisplay = true
  }

  override func mouseDown(with event: NSEvent) {
    let point = convert(event.locationInWindow, from: nil)
    currentStroke = [point]
    needsDisplay = true
  }

  override func mouseDragged(with event: NSEvent) {
    let point = convert(event.locationInWindow, from: nil)
    currentStroke.append(point)
    needsDisplay = true
  }

  override func mouseUp(with event: NSEvent) {
    if !currentStroke.isEmpty {
      strokes.append(currentStroke)
      currentStroke.removeAll()
      needsDisplay = true
    }
  }

  override func draw(_ dirtyRect: NSRect) {
    super.draw(dirtyRect)
    NSColor.white.setFill()
    dirtyRect.fill()

    NSColor.black.setStroke()
    for stroke in strokes + (currentStroke.isEmpty ? [] : [currentStroke]) {
      guard !stroke.isEmpty else { continue }
      let path = NSBezierPath()
      path.lineWidth = 3.0
      path.lineCapStyle = .round
      path.lineJoinStyle = .round
      path.move(to: stroke[0])
      if stroke.count == 1 {
        path.line(to: NSPoint(x: stroke[0].x + 0.5, y: stroke[0].y + 0.5))
      } else {
        for pt in stroke.dropFirst() {
          path.line(to: pt)
        }
      }
      path.stroke()
    }
  }

  func exportPngBase64() -> String? {
    let allStrokes = strokes + (currentStroke.isEmpty ? [] : [currentStroke])
    guard !allStrokes.isEmpty else { return nil }

    let scale: CGFloat = 2.0
    let width = Int(bounds.width * scale)
    let height = Int(bounds.height * scale)
    guard width > 0, height > 0 else { return nil }

    guard let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil,
      pixelsWide: width,
      pixelsHigh: height,
      bitsPerSample: 8,
      samplesPerPixel: 4,
      hasAlpha: true,
      isPlanar: false,
      colorSpaceName: .deviceRGB,
      bytesPerRow: 0,
      bitsPerPixel: 0
    ) else { return nil }

    rep.size = bounds.size
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
    NSGraphicsContext.current = ctx
    ctx.cgContext.clear(CGRect(origin: .zero, size: bounds.size))

    NSColor.black.setStroke()
    for stroke in allStrokes {
      guard !stroke.isEmpty else { continue }
      let path = NSBezierPath()
      path.lineWidth = 3.0
      path.lineCapStyle = .round
      path.lineJoinStyle = .round
      path.move(to: stroke[0])
      if stroke.count == 1 {
        path.line(to: NSPoint(x: stroke[0].x + 0.5, y: stroke[0].y + 0.5))
      } else {
        for pt in stroke.dropFirst() {
          path.line(to: pt)
        }
      }
      path.stroke()
    }

    guard let png = rep.representation(using: .png, properties: [:]) else { return nil }
    return png.base64EncodedString()
  }
}

@MainActor
private final class MacSignaturePanelController: NSObject, NSWindowDelegate {
  private let panel: NSPanel
  private let canvas: MacSignatureCanvasView
  private var onResult: ((String?) -> Void)?

  init(title: String, onResult: @escaping (String?) -> Void) {
    self.onResult = onResult
    self.panel = NSPanel(
      contentRect: NSRect(x: 0, y: 0, width: 480, height: 300),
      styleMask: [.titled, .closable],
      backing: .buffered,
      defer: false
    )
    self.canvas = MacSignatureCanvasView(frame: NSRect(x: 20, y: 64, width: 440, height: 216))
    super.init()

    panel.title = title
    panel.delegate = self
    panel.center()

    let contentView = NSView(frame: NSRect(x: 0, y: 0, width: 480, height: 300))
    contentView.addSubview(canvas)

    let clearButton = NSButton(title: "Clear", target: self, action: #selector(handleClear))
    clearButton.frame = NSRect(x: 20, y: 18, width: 80, height: 32)
    clearButton.bezelStyle = .rounded
    contentView.addSubview(clearButton)

    let cancelButton = NSButton(title: "Cancel", target: self, action: #selector(handleCancel))
    cancelButton.frame = NSRect(x: 292, y: 18, width: 80, height: 32)
    cancelButton.bezelStyle = .rounded
    contentView.addSubview(cancelButton)

    let doneButton = NSButton(title: "Done", target: self, action: #selector(handleDone))
    doneButton.frame = NSRect(x: 380, y: 18, width: 80, height: 32)
    doneButton.bezelStyle = .rounded
    doneButton.keyEquivalent = "\r"
    contentView.addSubview(doneButton)

    panel.contentView = contentView
  }

  func show() {
    panel.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }

  @objc private func handleClear() {
    canvas.clear()
  }

  @objc private func handleCancel() {
    finish(nil)
  }

  @objc private func handleDone() {
    finish(canvas.exportPngBase64())
  }

  func windowWillClose(_ notification: Notification) {
    finish(nil)
  }

  private func finish(_ value: String?) {
    guard let callback = onResult else { return }
    onResult = nil
    panel.orderOut(nil)
    callback(value)
  }
}
#endif

final class HybridExampleFs: HybridExampleFsSpec {
  #if canImport(UIKit)
  private var activePickerDelegate: PdfPickerDelegate?
  #elseif canImport(AppKit)
  private var activeSignatureController: MacSignaturePanelController?
  #endif

  func getTempDirectory() throws -> String {
    let dir = NSTemporaryDirectory()
    return dir.hasSuffix("/") ? String(dir.dropLast()) : dir
  }

  func getFileSize(path: String) throws -> Double {
    let attrs = try? FileManager.default.attributesOfItem(atPath: path)
    return (attrs?[.size] as? NSNumber)?.doubleValue ?? 0
  }

  func pickPdf() throws -> any Promise<PickedPdf?> {
    let promise = Promise___ExampleFs__SwiftContainer_swift__Optional___ExampleFs__PickedPdf_.pending()
    #if canImport(UIKit)
    DispatchQueue.main.async {
      guard let presenter = findTopViewController() else {
        promise.resolve(result: nil)
        return
      }
      let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.pdf], asCopy: true)
      picker.allowsMultipleSelection = false
      let delegate = PdfPickerDelegate { [weak self] picked in
        self?.activePickerDelegate = nil
        promise.resolve(result: picked)
      }
      self.activePickerDelegate = delegate
      picker.delegate = delegate
      presenter.present(picker, animated: true)
    }
    #elseif canImport(AppKit)
    DispatchQueue.main.async {
      let panel = NSOpenPanel()
      panel.allowedContentTypes = [UTType.pdf]
      panel.allowsMultipleSelection = false
      panel.canChooseDirectories = false
      panel.canChooseFiles = true
      panel.begin { response in
        guard response == .OK, let url = panel.url else {
          promise.resolve(result: nil)
          return
        }
        let fileName = url.lastPathComponent.isEmpty ? "document.pdf" : url.lastPathComponent
        let tempDir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        let destURL = tempDir.appendingPathComponent("picked-\(UUID().uuidString).pdf")
        do {
          if FileManager.default.fileExists(atPath: destURL.path) {
            try FileManager.default.removeItem(at: destURL)
          }
          try FileManager.default.copyItem(at: url, to: destURL)
          let attrs = try FileManager.default.attributesOfItem(atPath: destURL.path)
          let size = (attrs[.size] as? NSNumber)?.doubleValue ?? 0
          promise.resolve(result: PickedPdf(path: destURL.path, name: fileName, sizeBytes: size))
        } catch {
          promise.resolve(result: nil)
        }
      }
    }
    #else
    promise.resolve(result: nil)
    #endif
    return promise
  }

  func shareFile(path: String) throws -> any Promise<Void> {
    let promise = Promise_void.pending()
    #if canImport(UIKit)
    DispatchQueue.main.async {
      guard let presenter = findTopViewController() else {
        promise.resolve()
        return
      }
      let url = URL(fileURLWithPath: path)
      let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
      if let popover = controller.popoverPresentationController {
        popover.sourceView = presenter.view
        popover.sourceRect = CGRect(
          x: presenter.view.bounds.midX,
          y: presenter.view.bounds.midY,
          width: 1,
          height: 1
        )
      }
      controller.completionWithItemsHandler = { _, _, _, _ in
        promise.resolve()
      }
      presenter.present(controller, animated: true)
    }
    #elseif canImport(AppKit)
    DispatchQueue.main.async {
      let sourceURL = URL(fileURLWithPath: path)
      let panel = NSSavePanel()
      panel.allowedContentTypes = [UTType.pdf]
      panel.nameFieldStringValue = sourceURL.lastPathComponent
      panel.begin { response in
        if response == .OK, let destURL = panel.url {
          try? FileManager.default.removeItem(at: destURL)
          try? FileManager.default.copyItem(at: sourceURL, to: destURL)
        }
        promise.resolve()
      }
    }
    #else
    promise.resolve()
    #endif
    return promise
  }

  func captureSignature(title: String?) throws -> any Promise<String?> {
    let promise = Promise_swift__Optional_swift__String_.pending()
    #if canImport(UIKit) && canImport(PencilKit)
    let resolvedTitle = title ?? "Draw Signature"
    DispatchQueue.main.async {
      guard let presenter = findTopViewController() else {
        promise.resolve(result: nil)
        return
      }
      let pad = PencilKitSignatureController(title: resolvedTitle) { base64 in
        promise.resolve(result: base64)
      }
      let nav = UINavigationController(rootViewController: pad)
      nav.modalPresentationStyle = .pageSheet
      nav.presentationController?.delegate = pad
      presenter.present(nav, animated: true)
    }
    #elseif canImport(AppKit)
    let resolvedTitle = title ?? "Draw Signature"
    DispatchQueue.main.async {
      let controller = MacSignaturePanelController(title: resolvedTitle) { [weak self] base64 in
        self?.activeSignatureController = nil
        promise.resolve(result: base64)
      }
      self.activeSignatureController = controller
      controller.show()
    }
    #else
    promise.resolve(result: nil)
    #endif
    return promise
  }

  func getOrCreateSigningCertificate(commonName: String) throws -> any Promise<String> {
    return Promise_swift__String.parallel {
      return try SelfSignedCertSigner.shared.getOrCreateCertificate(commonName: commonName)
    }
  }

  func signDigest(digestBase64: String) throws -> any Promise<String> {
    return Promise_swift__String.parallel {
      return try SelfSignedCertSigner.shared.signDigest(digestBase64: digestBase64)
    }
  }
}
