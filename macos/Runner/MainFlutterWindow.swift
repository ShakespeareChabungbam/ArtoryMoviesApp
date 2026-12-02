import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    self.minSize = NSSize(width: 380, height: 500)
    self.backgroundColor = NSColor(calibratedRed: 245.0 / 255.0, green: 245.0 / 255.0, blue: 240.0 / 255.0, alpha: 1)
    self.appearance = NSAppearance(named: .aqua)
    self.title = "Artory"
    self.titleVisibility = .hidden
    self.titlebarAppearsTransparent = true

    if !self.setFrameUsingName("ArtoryMainWindow") {
      let visible = NSScreen.main?.visibleFrame ?? windowFrame
      self.setContentSize(NSSize(width: min(1200, visible.width * 0.9), height: min(820, visible.height * 0.88)))
      self.center()
    }
    self.setFrameAutosaveName("ArtoryMainWindow")

    RegisterGeneratedPlugins(registry: flutterViewController)

    let glassRegistrar = flutterViewController.registrar(forPlugin: "PlayerGlass")
    glassRegistrar.register(PlayerGlassViewFactory(), withId: "artory/player-glass")

    super.awakeFromNib()
  }
}

private final class PlayerGlassViewFactory: NSObject, FlutterPlatformViewFactory {
  func create(withViewIdentifier viewId: Int64, arguments args: Any?) -> NSView {
    let glass = PlayerGlassView(frame: .zero)
    glass.material = .hudWindow
    glass.blendingMode = .withinWindow
    glass.state = .active
    glass.appearance = NSAppearance(named: .darkAqua)
    glass.wantsLayer = true
    glass.layer?.cornerRadius = 20
    glass.layer?.masksToBounds = true
    glass.setAccessibilityElement(false)
    return glass
  }
}

private final class PlayerGlassView: NSVisualEffectView {
  override func hitTest(_ point: NSPoint) -> NSView? {
    // Let the playback buttons and the video receive their own input.
    return nil
  }
}
