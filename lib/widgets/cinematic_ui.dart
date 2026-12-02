import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_theme.dart';
import 'brand_graphics.dart';
import 'editorial_motion.dart';

/// Animates interaction only; leaves pan gestures available to scroll views.
class CinematicPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final double hoverScale;

  const CinematicPressable({
    super.key,
    required this.child,
    this.onTap,
    this.label,
    this.hoverScale = 1.012,
  });

  @override
  State<CinematicPressable> createState() => _CinematicPressableState();
}

class _CinematicPressableState extends State<CinematicPressable> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.onTap != null;
    return Semantics(
      button: active,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        enabled: active,
        mouseCursor: active ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        onShowHoverHighlight: (value) => setState(() => _hovered = value),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: active ? (_) => setState(() => _pressed = true) : null,
          onTapUp: active ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: active ? () => setState(() => _pressed = false) : null,
          child: AnimatedScale(
            scale: !active
                ? 1
                : (_pressed
                    ? 0.965
                    : (_hovered || _focused ? widget.hoverScale : 1)),
            duration: AppTheme.motion(context, _pressed ? 110 : 420),
            curve: _pressed ? AppTheme.curve : Curves.easeOutBack,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: _focused
                    ? Border.all(color: AppTheme.accent, width: 2)
                    : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class CinematicButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool secondary;
  final bool compact;

  const CinematicButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.secondary = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = secondary ? Colors.white : AppTheme.background;
    return CinematicPressable(
      onTap: onTap,
      label: label,
      child: Container(
        constraints: BoxConstraints(minHeight: compact ? 44 : 48),
        padding:
            EdgeInsets.symmetric(horizontal: compact ? 16 : 24, vertical: 12),
        decoration: BoxDecoration(
          color: secondary ? const Color(0xB3545454) : AppTheme.ink,
          borderRadius: BorderRadius.circular(4),
          border: secondary
              ? Border.all(color: Colors.white.withValues(alpha: 0.12))
              : null,
          boxShadow: secondary
              ? null
              : [
                  BoxShadow(
                      color: Colors.white.withValues(alpha: 0.18),
                      blurRadius: 22,
                      spreadRadius: -4),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: foreground, size: compact ? 19 : 22),
            const SizedBox(width: 8),
            Flexible(
              child: Text(label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontSize: compact ? 13 : 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  )),
            ),
          ],
        ),
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const SectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => EditorialReveal(
          child: Padding(
        padding: EdgeInsets.fromLTRB(
            AppTheme.gutter(context), 20, AppTheme.gutter(context), 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 3,
                      height: MediaQuery.sizeOf(context).width >= 800 ? 22 : 18,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.accent,
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: [
                          BoxShadow(
                              color: AppTheme.accent.withValues(alpha: 0.7),
                              blurRadius: 8),
                        ],
                      ),
                    ),
                    Flexible(
                      child: Text(title,
                          style: TextStyle(
                              fontSize: MediaQuery.sizeOf(context).width >= 800
                                  ? 23
                                  : 19,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4)),
                    ),
                  ]),
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 13),
                      child: Text(subtitle!,
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.muted)),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ));
}

class ScreenHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;

  const ScreenHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => EditorialReveal(
          child: Padding(
        padding: EdgeInsets.fromLTRB(
            AppTheme.gutter(context), 32, AppTheme.gutter(context), 28),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                        fontSize:
                            MediaQuery.sizeOf(context).width >= 800 ? 40 : 32,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1,
                      )),
                  const SizedBox(height: 10),
                  Text(subtitle,
                      style: const TextStyle(
                          color: AppTheme.muted, fontSize: 14, height: 1.5)),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ));
}

class CinematicEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  const CinematicEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 80,
                width: 80,
                decoration: const BoxDecoration(
                  color: AppTheme.elevated,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppTheme.accent, size: 32),
              ),
              const SizedBox(height: 22),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6)),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Text(message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: AppTheme.muted, fontSize: 14, height: 1.65)),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 24),
                CinematicButton(
                    label: 'Try again', icon: Icons.refresh, onTap: onRetry!),
              ],
            ],
          ),
        ),
      );
}

class FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        child: CinematicPressable(
          label: label,
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppTheme.motion(context),
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            decoration: BoxDecoration(
              color: selected ? AppTheme.ink : Colors.transparent,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                  color: selected ? AppTheme.ink : const Color(0xFF777777)),
            ),
            child: Text(label,
                style: TextStyle(
                    color: selected ? AppTheme.background : AppTheme.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ),
        ),
      );
}

class ArtoryWordmark extends StatelessWidget {
  final bool inverse;

  const ArtoryWordmark({super.key, this.inverse = false});

  @override
  Widget build(BuildContext context) {
    final color = inverse ? AppTheme.ink : const Color(0xFFE50914);
    final mark = Text(
      'ARTORY',
      style: const TextStyle(
        fontSize: 33,
        fontWeight: FontWeight.w900,
        letterSpacing: 2,
        height: 1,
      ).copyWith(color: color, shadows: [
        Shadow(color: color.withValues(alpha: 0.3), blurRadius: 12),
      ]),
    );
    final lockup = Row(mainAxisSize: MainAxisSize.min, children: [
      const ArtoryMark(size: 32),
      const SizedBox(width: 8),
      mark,
    ]);
    if (MediaQuery.disableAnimationsOf(context)) return lockup;
    // One light sweep when the logo first appears.
    return lockup.animate().shimmer(
        delay: const Duration(milliseconds: 500),
        duration: const Duration(milliseconds: 1600),
        color: Colors.white.withValues(alpha: 0.85),
        angle: 0.5);
  }
}
