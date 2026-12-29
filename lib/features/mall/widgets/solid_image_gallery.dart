/// 纯 Flutter 全屏双指缩放图片画廊组件（零新增三方库）。
///
/// 统一复用承载三类高清查看场景：商品主图轮播、结构化详情 `IMAGE` 块、
/// 以及售后详情 2 小时预签名凭证大图；内部复用 [SolidNetworkImage] 去查询参数
/// 稳定磁盘缓存键并提升解码宽度上限至 `1600`。
///
/// 作者：Ateng
/// 日期：2026-12-28
library;

import 'package:flutter/material.dart';

import '../../../core/theme/solid_theme.dart';
import '../../../core/widgets/solid_network_image.dart';
import '../l10n/mall_l10n.dart';

/// 画廊单个图片项模型。
final class SolidGalleryItem {
  /// 构造画廊图片项。
  const SolidGalleryItem({required this.url, this.caption});

  /// 图片相对路径或完整 HTTPS / 预签名地址。
  final String url;

  /// 可选底部说明文案。
  final String? caption;
}

/// 打开全屏双指缩放画廊模态路由。
Future<void> showSolidImageGallery(
  BuildContext context, {
  required List<SolidGalleryItem> items,
  required String baseUrl,
  int initialIndex = 0,
}) {
  if (items.isEmpty) {
    return Future<void>.value();
  }
  final safeIndex = initialIndex.clamp(0, items.length - 1);
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => SolidImageGalleryPage(
        items: items,
        baseUrl: baseUrl,
        initialIndex: safeIndex,
      ),
    ),
  );
}

/// 全屏双指缩放图片画廊页面。
class SolidImageGalleryPage extends StatefulWidget {
  /// 构造图片画廊页面。
  const SolidImageGalleryPage({
    super.key,
    required this.items,
    required this.baseUrl,
    this.initialIndex = 0,
  });

  /// 待预览图片列表。
  final List<SolidGalleryItem> items;

  /// 后端基础地址（用于拼接相对媒体路径）。
  final String baseUrl;

  /// 初始选中索引。
  final int initialIndex;

  @override
  State<SolidImageGalleryPage> createState() => _SolidImageGalleryPageState();
}

class _SolidImageGalleryPageState extends State<SolidImageGalleryPage> {
  late final PageController _pageController;
  late int _currentIndex;
  bool _isZoomed = false;
  final Map<int, TransformationController> _transformControllers =
      <int, TransformationController>{};
  TapDownDetails? _lastDoubleTapDown;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.items.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.items.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (final controller in _transformControllers.values) {
      controller.dispose();
    }
    _transformControllers.clear();
    super.dispose();
  }

  TransformationController _controllerFor(int index) {
    return _transformControllers.putIfAbsent(
      index,
      TransformationController.new,
    );
  }

  void _syncZoomState(int index) {
    final zoomed = _controllerFor(index).value.getMaxScaleOnAxis() > 1.05;
    if (zoomed != _isZoomed && mounted) {
      setState(() => _isZoomed = zoomed);
    }
  }

  void _toggleZoom(int index) {
    final controller = _controllerFor(index);
    final currentScale = controller.value.getMaxScaleOnAxis();
    if (currentScale > 1.05) {
      controller.value = Matrix4.identity();
      _syncZoomState(index);
      return;
    }
    final position = _lastDoubleTapDown?.localPosition;
    if (position == null) {
      controller.value = Matrix4.diagonal3Values(2.5, 2.5, 1);
      _syncZoomState(index);
      return;
    }
    const targetScale = 2.5;
    final matrix = Matrix4.identity()
      ..translateByDouble(
        -position.dx * (targetScale - 1),
        -position.dy * (targetScale - 1),
        0,
        1,
      )
      ..scaleByDouble(targetScale, targetScale, 1, 1);
    controller.value = matrix;
    _syncZoomState(index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = MallL10n.of(context);
    final total = widget.items.length;
    final activeCaption = total == 0
        ? ''
        : (widget.items[_currentIndex].caption?.trim() ?? '');

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            if (total > 0)
              PageView.builder(
                key: const ValueKey<String>('solid_gallery_page_view'),
                controller: _pageController,
                physics: _isZoomed
                    ? const NeverScrollableScrollPhysics()
                    : null,
                itemCount: total,
                onPageChanged: (index) => setState(() {
                  _currentIndex = index;
                  _isZoomed =
                      _controllerFor(index).value.getMaxScaleOnAxis() > 1.05;
                }),
                itemBuilder: (context, index) {
                  final item = widget.items[index];
                  final controller = _controllerFor(index);
                  return GestureDetector(
                    key: ValueKey<String>('solid_gallery_item_$index'),
                    onDoubleTapDown: (details) => _lastDoubleTapDown = details,
                    onDoubleTap: () => _toggleZoom(index),
                    child: Center(
                      child: InteractiveViewer(
                        transformationController: controller,
                        panEnabled: _isZoomed,
                        minScale: 1.0,
                        maxScale: 4.0,
                        onInteractionEnd: (_) => _syncZoomState(index),
                        child: SolidNetworkImage(
                          url: item.url,
                          baseUrl: widget.baseUrl,
                          fit: BoxFit.contain,
                          memCacheWidth: 1600,
                          placeholder: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white70,
                            ),
                          ),
                          errorWidget: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Icon(
                                  Icons.broken_image_outlined,
                                  color: Colors.white54,
                                  size: 40,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  l10n.galleryLoadFailed,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            Positioned(
              top: 8,
              left: 12,
              right: 12,
              child: Row(
                children: <Widget>[
                  IconButton(
                    key: const ValueKey<String>('solid_gallery_close_button'),
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                  const Spacer(),
                  if (total > 0)
                    Container(
                      key: const ValueKey<String>('solid_gallery_counter'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x99000000),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${_currentIndex + 1} / $total',
                        style: SolidTheme.tabularFigures(
                          const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (activeCaption.isNotEmpty) ...<Widget>[
                    Text(
                      activeCaption,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    l10n.galleryZoomHint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
