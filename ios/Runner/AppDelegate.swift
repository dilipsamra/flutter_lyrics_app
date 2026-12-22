import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}

/// Scene delegate that also forwards opened URLs to app-delegate plugins.
///
/// Under the UIScene lifecycle iOS delivers URLs (e.g. Spotify's
/// `punjabilyrics://spotify-login-callback` redirect) to
/// `scene(_:openURLContexts:)`. FlutterSceneDelegate only passes those to
/// plugins registered for scene callbacks; spotify_sdk 3.x only implements
/// `application(_:open:options:)`, so without this the Spotify login would
/// never complete.
class SceneDelegate: FlutterSceneDelegate {
  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    // Scene-aware plugins first, as Flutter normally does.
    super.scene(scene, openURLContexts: URLContexts)
    guard let appDelegate = UIApplication.shared.delegate else { return }
    for context in URLContexts {
      _ = appDelegate.application?(UIApplication.shared, open: context.url, options: [:])
    }
  }
}
