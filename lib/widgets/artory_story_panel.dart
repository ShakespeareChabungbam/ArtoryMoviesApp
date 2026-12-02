import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'cinematic_ui.dart';
import 'editorial_motion.dart';
import 'movie_night_illustration.dart';

class ArtoryStoryPanel extends StatelessWidget {
  final VoidCallback onDiscover;

  const ArtoryStoryPanel({super.key, required this.onDiscover});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            AppTheme.gutter(context), 38, AppTheme.gutter(context), 40),
        child: EditorialReveal(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF21161B), Color(0xFF151419)],
              ),
              border: Border.all(color: const Color(0x15FFFFFF)),
            ),
            child: LayoutBuilder(builder: (context, constraints) {
              final wide = constraints.maxWidth >= 760 &&
                  constraints.maxWidth /
                          MediaQuery.textScalerOf(context).scale(1) >=
                      600;
              final copy = Padding(
                padding: EdgeInsets.fromLTRB(wide ? 48 : 26, wide ? 44 : 30,
                    wide ? 0 : 26, wide ? 44 : 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('MAKE A NIGHT OF IT',
                        style: TextStyle(
                            color: Color(0xFFFF7D87),
                            fontSize: 10,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 16),
                    Text('Good company.\nGreat cinema.',
                        style: AppTheme.headline(wide ? 48 : 36)),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 350),
                      child: const Text(
                        'Grab the popcorn. Find a favorite.\nYour next movie night starts here.',
                        style: TextStyle(
                            color: AppTheme.muted, fontSize: 14, height: 1.7),
                      ),
                    ),
                    const SizedBox(height: 24),
                    CinematicButton(
                      label: 'Find your next story',
                      icon: Icons.arrow_forward_rounded,
                      onTap: onDiscover,
                    ),
                  ],
                ),
              );
              const illustration = Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                child: MovieNightIllustration(),
              );
              return wide
                  ? Row(children: [
                      Expanded(flex: 5, child: copy),
                      const Expanded(flex: 6, child: illustration),
                    ])
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [copy, illustration]);
            }),
          ),
        ),
      );
}
