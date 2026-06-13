import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ClientBrandAssetImage extends StatelessWidget {
  const ClientBrandAssetImage({
    required this.assetPath,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.fallback,
    this.filterQuality = FilterQuality.high,
    super.key,
  });

  final String assetPath;
  final BoxFit fit;
  final Alignment alignment;
  final Widget? fallback;
  final FilterQuality filterQuality;

  static final Map<String, Future<_DecodedBrandAsset>> _assetCache = {};

  @override
  Widget build(BuildContext context) {
    final assetFuture = _assetCache.putIfAbsent(
      assetPath,
      () => _loadAsset(assetPath),
    );

    return FutureBuilder<_DecodedBrandAsset>(
      future: assetFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return _fallback(context);
        }

        final asset = snapshot.data!;
        if (asset.svgSource != null) {
          return SvgPicture.string(
            asset.svgSource!,
            fit: fit,
            alignment: alignment,
            placeholderBuilder: (_) => _fallback(context),
          );
        }

        if (asset.bytes != null) {
          return Image.memory(
            asset.bytes!,
            fit: fit,
            alignment: alignment,
            filterQuality: filterQuality,
            errorBuilder: (context, error, stackTrace) => _fallback(context),
          );
        }

        return _fallback(context);
      },
    );
  }

  Widget _fallback(BuildContext context) {
    return fallback ??
        const Icon(
          Icons.broken_image_outlined,
          color: Color(0xFF6E625B),
          size: 28,
        );
  }

  static Future<_DecodedBrandAsset> _loadAsset(String path) async {
    try {
      final data = await rootBundle.load(path);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final svgSource = _extractEmbeddedSvg(bytes);

      if (svgSource != null) {
        return _DecodedBrandAsset(svgSource: svgSource);
      }

      return _DecodedBrandAsset(bytes: bytes);
    } catch (_) {
      return const _DecodedBrandAsset();
    }
  }

  static String? _extractEmbeddedSvg(Uint8List bytes) {
    if (_isPng(bytes)) return null;

    try {
      final raw = utf8.decode(bytes, allowMalformed: true);
      final normalized = raw.replaceFirst('\uFEFF', '').trimLeft();
      final lowered = normalized.toLowerCase();

      if (!lowered.startsWith('<svg') && !lowered.startsWith('<?xml')) {
        return null;
      }

      final start = lowered.indexOf('<svg');
      final end = lowered.lastIndexOf('</svg>');
      if (start == -1 || end == -1 || end <= start) return null;
      return normalized.substring(start, end + '</svg>'.length);
    } catch (_) {
      return null;
    }
  }

  static bool _isPng(Uint8List bytes) {
    if (bytes.length < 8) return false;
    const signature = <int>[137, 80, 78, 71, 13, 10, 26, 10];
    for (var i = 0; i < signature.length; i++) {
      if (bytes[i] != signature[i]) return false;
    }
    return true;
  }
}

class _DecodedBrandAsset {
  const _DecodedBrandAsset({this.svgSource, this.bytes});

  final String? svgSource;
  final Uint8List? bytes;
}
