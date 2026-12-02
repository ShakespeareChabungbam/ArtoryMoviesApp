import 'package:flutter/material.dart';

import '../models/streaming_server.dart';
import '../theme/app_theme.dart';
import 'cinematic_ui.dart';

class ServerPicker extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const ServerPicker(
      {super.key, required this.selectedIndex, required this.onSelected});

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.97,
        expand: false,
        builder: (context, controller) => ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          child: ColoredBox(
            color: AppTheme.surface,
            child: Scrollbar(
              controller: controller,
              thumbVisibility: true,
              thickness: 3,
              radius: const Radius.circular(4),
              child: CustomScrollView(
                key: const ValueKey('server-picker-scroll'),
                controller: controller,
                physics: const ClampingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                              child: Container(
                                  height: 4,
                                  width: 34,
                                  decoration: BoxDecoration(
                                      color: AppTheme.line,
                                      borderRadius: BorderRadius.circular(4)))),
                          const SizedBox(height: 22),
                          const Text('Choose a server',
                              style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.8)),
                          const SizedBox(height: 7),
                          const Text(
                              'Switch sources anytime. Playback retries when a server reports a failure.',
                              style: TextStyle(
                                  color: AppTheme.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList.builder(
                      itemCount: StreamingServer.all.length,
                      itemBuilder: (context, index) {
                        final server = StreamingServer.all[index];
                        final selected = selectedIndex == index;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: Semantics(
                            selected: selected,
                            child: CinematicPressable(
                              label: 'Server ${index + 1}, ${server.name}',
                              onTap: () => onSelected(index),
                              child: Container(
                                key: ValueKey('server-option-$index'),
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppTheme.highlight
                                      : AppTheme.background,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                      color: selected
                                          ? AppTheme.accent
                                          : AppTheme.line),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 35,
                                      height: 35,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                          color: AppTheme.surface,
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                      child: Text('${index + 1}',
                                          style: TextStyle(
                                              color: selected
                                                  ? AppTheme.accent
                                                  : AppTheme.muted,
                                              fontWeight: FontWeight.w600)),
                                    ),
                                    const SizedBox(width: 13),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(server.name,
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 5),
                                          Text(server.description,
                                              style: const TextStyle(
                                                  fontSize: 10,
                                                  color: AppTheme.muted)),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                        selected
                                            ? Icons.check_circle_rounded
                                            : Icons.chevron_right_rounded,
                                        color: selected
                                            ? AppTheme.accent
                                            : AppTheme.muted,
                                        size: 21),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(24, 12, 24,
                          MediaQuery.viewPaddingOf(context).bottom + 25),
                      child: const Text(
                          'Availability varies by title and network. Hindi audio is available on supported titles.',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(color: AppTheme.muted, fontSize: 10)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
