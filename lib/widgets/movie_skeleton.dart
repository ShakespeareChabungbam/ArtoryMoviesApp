import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/app_theme.dart';

class MovieSkeleton extends StatelessWidget {
  const MovieSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
        enabled: !MediaQuery.of(context).disableAnimations,
        period: const Duration(milliseconds: 1700),
        baseColor: AppTheme.surface,
        highlightColor: AppTheme.elevated,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            const SizedBox(height: 11),
            Container(height: 10, width: 90, color: Colors.white),
            const SizedBox(height: 8),
            Container(height: 8, width: 55, color: Colors.white),
            const SizedBox(height: 5),
          ],
        ),
      );
}

class HomeHeroSkeleton extends StatelessWidget {
  const HomeHeroSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Container(
        height: MediaQuery.sizeOf(context).width >= 760
            ? (MediaQuery.sizeOf(context).height * 0.73).clamp(520.0, 740.0)
            : (MediaQuery.sizeOf(context).height < 650 ? 430 : 580),
        decoration: const BoxDecoration(
            gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppTheme.elevated, AppTheme.background],
        )),
        padding: EdgeInsets.all(AppTheme.gutter(context)),
        alignment: Alignment.bottomLeft,
        child: Shimmer.fromColors(
          enabled: !MediaQuery.of(context).disableAnimations,
          baseColor: AppTheme.surface,
          highlightColor: AppTheme.elevated,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 10, width: 100, color: Colors.white),
              const SizedBox(height: 18),
              Container(height: 44, width: 240, color: Colors.white),
              const SizedBox(height: 13),
              Container(height: 13, width: 180, color: Colors.white),
              const SizedBox(height: 24),
              Container(
                height: 50,
                width: 145,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4)),
              ),
              const SizedBox(height: 42),
            ],
          ),
        ),
      );
}
