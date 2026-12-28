import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    openURLContexts URLContexts: Set<UIOpenURLContext>
  ) {
    // 必须调用 super 将 URL Scheme 回跳（微信/支付宝/深链）透传给 Flutter 插件体系。
    super.scene(scene, openURLContexts: URLContexts)
  }

  override func scene(
    _ scene: UIScene,
    continue userActivity: NSUserActivity
  ) {
    // 必须调用 super 将 Universal Link 回调透传给 Flutter 插件体系。
    super.scene(scene, continue: userActivity)
  }
}
