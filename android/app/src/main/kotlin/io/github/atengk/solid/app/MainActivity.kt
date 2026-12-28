package io.github.atengk.solid.app

import io.flutter.embedding.android.FlutterFragmentActivity

/**
 * 原生应用主入口 Activity。
 *
 * 继承 FlutterFragmentActivity 以满足 local_auth 生物识别弹窗（BiometricPrompt）的宿主契约。
 *
 * @author Ateng
 * @since 2026-12-28
 */
class MainActivity : FlutterFragmentActivity()
