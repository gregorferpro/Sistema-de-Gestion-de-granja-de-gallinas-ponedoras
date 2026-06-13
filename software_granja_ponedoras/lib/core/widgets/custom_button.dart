import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum CustomButtonVariant { primary, secondary, danger }

class CustomButton extends StatelessWidget {
  const CustomButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = CustomButtonVariant.primary,
    this.isLoading = false,
    this.fullWidth = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final CustomButtonVariant variant;
  final bool isLoading;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final style = _styleForVariant(variant);
    final enabled = !isLoading && onPressed != null;

    final child = isLoading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.1,
              color: Colors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 19),
                const SizedBox(width: 9),
              ],
              Flexible(child: Text(label)),
            ],
          );

    final button = ElevatedButton(
      onPressed: enabled ? onPressed : null,
      style: style,
      child: child,
    );

    if (!fullWidth) return button;
    return SizedBox(width: double.infinity, child: button);
  }

  ButtonStyle _styleForVariant(CustomButtonVariant value) {
    final isSecondary = value == CustomButtonVariant.secondary;
    final isDanger = value == CustomButtonVariant.danger;

    final Color baseBackground = isSecondary
        ? AppTheme.warmCream
        : isDanger
        ? AppTheme.danger
        : AppTheme.primaryGreen;

    final Color baseForeground = isSecondary ? AppTheme.primaryGreen : Colors.white;
    final Color borderColor = isSecondary ? AppTheme.primaryGreen : baseBackground;

    return ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(120, 48)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, letterSpacing: 0),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      elevation: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return 0;
        if (states.contains(WidgetState.pressed)) return 0;
        if (states.contains(WidgetState.hovered)) return 1;
        return 0;
      }),
      side: WidgetStateProperty.resolveWith((states) {
        final disabled = states.contains(WidgetState.disabled);
        if (disabled) {
          return BorderSide(color: borderColor.withValues(alpha: 0.4));
        }
        return BorderSide(color: borderColor, width: isSecondary ? 1.4 : 1);
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        final disabled = states.contains(WidgetState.disabled);
        if (disabled) return baseForeground.withValues(alpha: 0.68);
        return baseForeground;
      }),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        final disabled = states.contains(WidgetState.disabled);
        final hovered = states.contains(WidgetState.hovered);
        final focused = states.contains(WidgetState.focused);
        final pressed = states.contains(WidgetState.pressed);

        if (disabled) {
          return isSecondary
              ? AppTheme.warmCream.withValues(alpha: 0.7)
              : baseBackground.withValues(alpha: 0.55);
        }
        if (isSecondary) {
          if (pressed) return AppTheme.primaryGreen.withValues(alpha: 0.12);
          if (hovered || focused) return AppTheme.primaryGreen.withValues(alpha: 0.08);
          return baseBackground;
        }
        if (pressed) return _darken(baseBackground, 0.12);
        if (hovered || focused) return _lighten(baseBackground, 0.07);
        return baseBackground;
      }),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused)) {
          return Colors.white.withValues(alpha: isSecondary ? 0.0 : 0.06);
        }
        if (states.contains(WidgetState.pressed)) {
          return Colors.black.withValues(alpha: isSecondary ? 0.05 : 0.08);
        }
        return null;
      }),
    );
  }

  Color _lighten(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  Color _darken(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }
}
