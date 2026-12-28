/// Sign in with Apple 原生授权门面（仅 iOS 可用，纯 Dart `crypto` 计算 SHA-256 nonce）。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'platform_exceptions.dart';

/// Apple 授权返回的结构化凭据值对象（排除敏感令牌出 `toString()`）。
final class AppleAuthCredential {
  /// 构造 Apple 授权凭据。
  const AppleAuthCredential({
    required this.identityToken,
    required this.authorizationCode,
    required this.rawNonce,
    required this.nonce,
    this.nickname,
  });

  /// Apple 签发的 RS256 身份令牌 JWT。
  final String identityToken;

  /// Apple 一次性授权码（服务端用于换取注销吊销专用 `refresh_token`）。
  final String authorizationCode;

  /// 客户端生成的原始随机 nonce。
  final String rawNonce;

  /// 传入 Apple SDK 的 SHA-256 十六进制摘要 nonce。
  final String nonce;

  /// 首次授权时由 Apple 返回的用户姓名拼接值（后续登录通常为 `null`）。
  final String? nickname;

  @override
  String toString() =>
      'AppleAuthCredential(hasToken=${identityToken.isNotEmpty}, hasNickname=${nickname != null})';
}

const String _nonceCharset =
    '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';

/// 生成防重放攻击的加密安全随机 `rawNonce` 字符串。
String generateAppleRawNonce([int length = 32]) {
  final random = Random.secure();
  return List<String>.generate(
    length,
    (_) => _nonceCharset[random.nextInt(_nonceCharset.length)],
  ).join();
}

/// 计算输入字符串的 UTF-8 SHA-256 小写十六进制摘要。
String sha256Hex(String input) => sha256.convert(utf8.encode(input)).toString();

/// 组合 Apple 首次授权返回的名与姓（空值返回 `null`，超 64 字符安全裁剪）。
String? composeAppleNickname({String? givenName, String? familyName}) {
  final parts = <String>[
    if (familyName != null && familyName.trim().isNotEmpty) familyName.trim(),
    if (givenName != null && givenName.trim().isNotEmpty) givenName.trim(),
  ];
  if (parts.isEmpty) {
    return null;
  }
  final combined = parts.join(' ').trim();
  return combined.length > 64 ? combined.substring(0, 64) : combined;
}

/// Sign in with Apple 原生门面抽象契约。
abstract interface class AppleAuthFacade {
  /// 当前运行平台是否允许展示并触发 Sign in with Apple（严格仅 iOS）。
  bool isAvailable(TargetPlatform platform);

  /// 发起原生 Sign in with Apple 授权并返回结构化凭据。
  Future<AppleAuthCredential> requestCredential({
    required TargetPlatform platform,
  });
}

/// 基于 `sign_in_with_apple` v8 的默认实现。
final class PluginAppleAuthFacade implements AppleAuthFacade {
  /// 构造默认 Apple 授权门面。
  const PluginAppleAuthFacade();

  @override
  bool isAvailable(TargetPlatform platform) => platform == TargetPlatform.iOS;

  @override
  Future<AppleAuthCredential> requestCredential({
    required TargetPlatform platform,
  }) async {
    if (!isAvailable(platform)) {
      throw const PlatformUnavailableException(
        feature: 'apple_auth',
        reason: PlatformUnavailableReason.unsupportedPlatform,
        detail: 'Sign in with Apple is only available on iOS',
      );
    }

    final rawNonce = generateAppleRawNonce();
    final hashedNonce = sha256Hex(rawNonce);

    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const <AppleIDAuthorizationScopes>[
          AppleIDAuthorizationScopes.fullName,
          AppleIDAuthorizationScopes.email,
        ],
        nonce: hashedNonce,
      );
      final identityToken = credential.identityToken?.trim() ?? '';
      if (identityToken.isEmpty) {
        throw const PlatformUnavailableException(
          feature: 'apple_auth',
          reason: PlatformUnavailableReason.pluginError,
          detail: 'Apple identityToken is empty',
        );
      }
      return AppleAuthCredential(
        identityToken: identityToken,
        authorizationCode: credential.authorizationCode.trim(),
        rawNonce: rawNonce,
        nonce: hashedNonce,
        nickname: composeAppleNickname(
          givenName: credential.givenName,
          familyName: credential.familyName,
        ),
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) {
        throw const PlatformUnavailableException(
          feature: 'apple_auth',
          reason: PlatformUnavailableReason.userCancelled,
          detail: 'User cancelled Apple sign-in',
        );
      }
      throw PlatformUnavailableException(
        feature: 'apple_auth',
        reason: PlatformUnavailableReason.pluginError,
        detail: error.message,
      );
    } on SignInWithAppleNotSupportedException catch (error) {
      throw PlatformUnavailableException(
        feature: 'apple_auth',
        reason: PlatformUnavailableReason.unsupportedPlatform,
        detail: error.message,
      );
    } on PlatformUnavailableException {
      rethrow;
    } catch (error) {
      throw PlatformUnavailableException(
        feature: 'apple_auth',
        reason: PlatformUnavailableReason.pluginError,
        detail: error.toString(),
      );
    }
  }
}
