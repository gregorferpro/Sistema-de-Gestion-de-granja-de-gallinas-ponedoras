import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum BrandLogoVariant { icon, full, banner, sidebar }

class BrandLogo extends StatelessWidget {
  const BrandLogo({
    this.variant = BrandLogoVariant.full,
    this.assetPath,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.showText = false,
    this.compact = false,
    this.fallback,
    super.key,
  });

  const BrandLogo.icon({
    this.assetPath,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.showText = false,
    this.compact = false,
    this.fallback,
    super.key,
  }) : variant = BrandLogoVariant.icon;

  const BrandLogo.full({
    this.assetPath,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.showText = false,
    this.compact = false,
    this.fallback,
    super.key,
  }) : variant = BrandLogoVariant.full;

  const BrandLogo.banner({
    this.assetPath,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.showText = false,
    this.compact = false,
    this.fallback,
    super.key,
  }) : variant = BrandLogoVariant.banner;

  const BrandLogo.sidebar({
    this.assetPath,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.showText = true,
    this.compact = false,
    this.fallback,
    super.key,
  }) : variant = BrandLogoVariant.sidebar;

  final BrandLogoVariant variant;
  final String? assetPath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final bool showText;
  final bool compact;
  final Widget? fallback;

  static final Map<String, Future<_ResolvedAsset?>> _resolveCache = {};

  @override
  Widget build(BuildContext context) {
    if (variant == BrandLogoVariant.sidebar || showText) {
      return _buildSidebarLockup(context);
    }

    final child = _buildAsset(context);
    if (width != null || height != null) {
      return SizedBox(width: width, height: height, child: child);
    }
    return child;
  }

  Widget _buildSidebarLockup(BuildContext context) {
    final iconSize = compact ? 42.0 : 50.0;
    final boxSize = compact ? 54.0 : 62.0;
    final titleSize = compact ? 15.0 : 16.0;
    final subtitleSize = compact ? 11.0 : 12.0;

    return SizedBox(
      width: width,
      height: height,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: boxSize,
            height: boxSize,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBF7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE9D4C6)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: SizedBox(
                width: iconSize,
                height: iconSize,
                child: _buildAsset(
                  context,
                  forcedVariant: BrandLogoVariant.icon,
                  forcedFallback: const _DefaultIconFallback(),
                ),
              ),
            ),
          ),
          if (showText) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Av\u00edcola',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: titleSize,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                    ),
                  ),
                  Text(
                    'Santiaguito',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: titleSize,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Gesti\u00f3n av\u00edcola',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: const Color(0xFFF2D4A8).withValues(alpha: 0.95),
                      fontSize: subtitleSize,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAsset(
    BuildContext context, {
    BrandLogoVariant? forcedVariant,
    Widget? forcedFallback,
  }) {
    final effectiveVariant = forcedVariant ?? variant;
    final cacheKey = assetPath != null
        ? 'custom::$assetPath'
        : 'variant::${effectiveVariant.name}';
    final candidates = assetPath == null
        ? _candidatesForVariant(effectiveVariant)
        : [assetPath!];

    final assetFuture = _resolveCache.putIfAbsent(
      cacheKey,
      () => _resolveFirstExisting(candidates),
    );

    return FutureBuilder<_ResolvedAsset?>(
      future: assetFuture,
      builder: (context, snapshot) {
        final resolved = snapshot.data;
        if (resolved == null) {
          return forcedFallback ??
              fallback ??
              _defaultFallback(effectiveVariant);
        }

        if (resolved.isSvg) {
          return SvgPicture.memory(
            resolved.bytes,
            fit: fit,
            placeholderBuilder: (_) =>
                forcedFallback ??
                fallback ??
                _defaultFallback(effectiveVariant),
          );
        }

        return Image.memory(
          resolved.bytes,
          fit: fit,
          filterQuality: FilterQuality.high,
          errorBuilder: (context, error, stackTrace) =>
              forcedFallback ?? fallback ?? _defaultFallback(effectiveVariant),
        );
      },
    );
  }

  Widget _defaultFallback(BrandLogoVariant target) {
    if (target == BrandLogoVariant.icon || target == BrandLogoVariant.sidebar) {
      return const _DefaultIconFallback();
    }
    return const _DefaultTextFallback();
  }

  List<String> _candidatesForVariant(BrandLogoVariant value) {
    return switch (value) {
      BrandLogoVariant.icon => const [
        'assets/images/logo_icon_santiaguito.png',
      ],
      BrandLogoVariant.full => const [
        'assets/images/logo_full_santiaguito.png',
      ],
      BrandLogoVariant.banner => const [
        'assets/images/Banner_santiaguito.png',
        'assets/images/logo_full_santiaguito.png',
      ],
      BrandLogoVariant.sidebar => const [
        'assets/images/logo_icon_santiaguito.png',
      ],
    };
  }

  static Future<_ResolvedAsset?> _resolveFirstExisting(
    List<String> candidates,
  ) async {
    for (final path in candidates) {
      try {
        final data = await rootBundle.load(path);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        return _ResolvedAsset(
          path: path,
          bytes: bytes,
          isSvg: _looksLikeSvg(bytes),
        );
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  static bool _looksLikeSvg(Uint8List bytes) {
    if (_isPng(bytes) || _isJpeg(bytes) || _isGif(bytes) || _isWebp(bytes)) {
      return false;
    }

    final sampleLength = bytes.length < 2048 ? bytes.length : 2048;
    final sample = utf8
        .decode(bytes.sublist(0, sampleLength), allowMalformed: true)
        .trimLeft()
        .toLowerCase();

    if (sample.startsWith('<?xml')) {
      return sample.contains('<svg');
    }
    return sample.startsWith('<svg') || sample.contains('<svg ');
  }

  static bool _isPng(Uint8List bytes) {
    if (bytes.length < 8) return false;
    return bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A;
  }

  static bool _isJpeg(Uint8List bytes) {
    if (bytes.length < 2) return false;
    return bytes[0] == 0xFF && bytes[1] == 0xD8;
  }

  static bool _isGif(Uint8List bytes) {
    if (bytes.length < 6) return false;
    final header = ascii.decode(bytes.sublist(0, 6), allowInvalid: true);
    return header == 'GIF87a' || header == 'GIF89a';
  }

  static bool _isWebp(Uint8List bytes) {
    if (bytes.length < 12) return false;
    final riff = ascii.decode(bytes.sublist(0, 4), allowInvalid: true);
    final webp = ascii.decode(bytes.sublist(8, 12), allowInvalid: true);
    return riff == 'RIFF' && webp == 'WEBP';
  }
}

class _ResolvedAsset {
  const _ResolvedAsset({
    required this.path,
    required this.bytes,
    required this.isSvg,
  });

  final String path;
  final Uint8List bytes;
  final bool isSvg;
}

class _DefaultIconFallback extends StatelessWidget {
  const _DefaultIconFallback();

  @override
  Widget build(BuildContext context) {
    return const Icon(
      Icons.egg_alt_rounded,
      color: Color(0xFFC64226),
      size: 28,
    );
  }
}

class _DefaultTextFallback extends StatelessWidget {
  const _DefaultTextFallback();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Av\u00edcola Santiaguito',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Color(0xFF6F0D0D),
          fontWeight: FontWeight.w800,
          fontSize: 15,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

