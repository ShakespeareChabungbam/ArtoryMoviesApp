import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'cinematic_ui.dart';
import 'movie_night_illustration.dart';

const developerName = 'Shakespeare Chabungbam';

class DeveloperSignature extends StatelessWidget {
  final bool inverse;

  const DeveloperSignature({super.key, this.inverse = false});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF442025), Color(0xFF21171C)],
              ),
              border: Border.all(color: const Color(0xFF704047)),
            ),
            child: const Text('SC',
                style: TextStyle(
                    color: Color(0xFFFFC5C9),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5)),
          ),
          const SizedBox(width: 14),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('DEVELOPER',
                    style: TextStyle(
                        color: inverse ? Colors.white60 : AppTheme.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.8)),
                const SizedBox(height: 6),
                Text(developerName,
                    style: TextStyle(
                        color: inverse ? Colors.white : AppTheme.ink,
                        fontSize: 15,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3)),
              ],
            ),
          ),
        ],
      );
}

/// The creator remains accessible from every tab, including on a small phone.
class DeveloperCreditButton extends StatelessWidget {
  final bool extended;

  const DeveloperCreditButton({super.key, this.extended = false});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'Meet the developer',
        excludeFromSemantics: true,
        child: CinematicPressable(
          label: 'Meet the developer, $developerName',
          onTap: () => showDeveloperDetails(context),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            padding: EdgeInsets.symmetric(horizontal: extended ? 13 : 8),
            decoration: BoxDecoration(
              color: const Color(0xFF202024),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0x20FFFFFF)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Text('SC',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      letterSpacing: -0.5)),
              if (extended) ...[
                const SizedBox(width: 10),
                const Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Created by',
                          style: TextStyle(color: AppTheme.muted, fontSize: 9)),
                      Text('Shakespeare',
                          style: TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 12)),
                    ]),
              ],
            ]),
          ),
        ),
      );
}

Future<void> showDeveloperDetails(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppTheme.surface,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            28, 0, 28, 28 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Expanded(
                  child: Text('BEHIND THE SCREENS', style: AppTheme.eyebrow)),
              IconButton(
                  tooltip: 'Close developer details',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, size: 20)),
            ]),
            const MovieNightIllustration(),
            const SizedBox(height: 12),
            const DeveloperSignature(),
            const SizedBox(height: 22),
            Text('Made for the love of movies.', style: AppTheme.headline(30)),
            const SizedBox(height: 12),
            const Text(
                'Artory brings movies, series, and live TV together in one place. Designed and developed by Shakespeare Chabungbam.',
                style: TextStyle(
                    color: AppTheme.muted, fontSize: 14, height: 1.7)),
            const SizedBox(height: 26),
            CinematicButton(
                label: 'Back to the movies',
                icon: Icons.play_arrow_rounded,
                onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );

class WatermarkFooter extends StatelessWidget {
  const WatermarkFooter({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Color(0xFF0D0D10),
          border: Border(top: BorderSide(color: Color(0x18FFFFFF))),
        ),
        padding: EdgeInsets.symmetric(
            horizontal: AppTheme.gutter(context), vertical: 36),
        child: LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 760 &&
              MediaQuery.textScalerOf(context).scale(1) < 1.5;
          const brand = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: ArtoryWordmark()),
              SizedBox(height: 12),
              Text('A good night starts with a great story.',
                  style: TextStyle(
                      color: AppTheme.muted, fontSize: 12, height: 1.6)),
              SizedBox(height: 12),
              Text('MOVIES   /   SERIES   /   LIVE TV',
                  style: TextStyle(
                      color: Color(0xFF74747E),
                      fontSize: 9,
                      letterSpacing: 1.2)),
            ],
          );
          final credit = CinematicPressable(
            label: 'Meet the developer, $developerName',
            onTap: () => showDeveloperDetails(context),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 360),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0x20FFFFFF)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DeveloperSignature(),
                  SizedBox(height: 16),
                  Row(children: [
                    Icon(Icons.code_rounded, color: AppTheme.muted, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                        child: Text('Designed & developed with care',
                            style: TextStyle(
                                color: AppTheme.muted,
                                fontSize: 11,
                                height: 1.4))),
                    Icon(Icons.arrow_outward_rounded,
                        color: AppTheme.muted, size: 16),
                  ]),
                ],
              ),
            ),
          );
          return wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  const Expanded(child: brand),
                  const SizedBox(width: 40),
                  Flexible(child: credit),
                ])
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [brand, const SizedBox(height: 28), credit]);
        }),
      );
}
