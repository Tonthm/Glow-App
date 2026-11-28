import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/demo/demo_button.dart';
import 'features/guide/tour_screen.dart';
import 'features/room/room_screen.dart';
import 'features/schedule/schedule_screen.dart';
import 'features/stats/stats_screen.dart';
import 'features/tonight/tonight_screen.dart';
import 'providers.dart';
import 'theme/tokens.dart';
import 'theme/glow_colors.dart';
import 'theme/widgets/glow_motion.dart';

const _tabs = [TonightScreen(), ScheduleScreen(), StatsScreen(), RoomScreen()];

class _TabSpec {
  final IconData outlined;
  final String label;

  /// The sleep tab keeps the accent color when another tab is selected.
  final bool main;

  const _TabSpec({
    required this.outlined,
    required this.label,
    this.main = false,
  });
}

const _tabSpecs = [
  _TabSpec(outlined: Icons.bedtime_outlined, label: 'นอน', main: true),
  _TabSpec(outlined: Icons.calendar_today_outlined, label: 'ตาราง'),
  _TabSpec(outlined: Icons.bar_chart_outlined, label: 'สถิติ'),
  _TabSpec(outlined: Icons.badge_outlined, label: 'บัตร'),
];

/// Four labelled tabs in the floating capsule from the Figma design.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with SingleTickerProviderStateMixin {
  late final _pageFade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    value: 1,
  );

  @override
  void dispose() {
    _pageFade.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showFirstTour());
  }

  /// Only right after setup (section 21).
  Future<void> _showFirstTour() async {
    final guide = await ref.read(guideRepositoryProvider).get();
    if (guide.tourPending && mounted) await openTour(context);
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(selectedTabIndexProvider);
    final theme = Theme.of(context);
    final duration = glowMotionDuration(context, 160);
    ref.listen(selectedTabIndexProvider, (before, after) {
      if (before == after) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _pageFade.value = 1;
      } else {
        _pageFade.forward(from: 0);
      }
    });

    return Scaffold(
      body: Stack(
        children: [
          FadeTransition(
            opacity: MediaQuery.disableAnimationsOf(context)
                ? const AlwaysStoppedAnimation(1.0)
                : _pageFade,
            alwaysIncludeSemantics: true,
            child: IndexedStack(index: index, children: _tabs),
          ),
          // Top middle: clear of titles, actions, and the main button.
          if (kDebugMode)
            const SafeArea(
              child: Align(alignment: Alignment.topCenter, child: DemoButton()),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Material(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(GlowRadius.pill),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                for (final (i, spec) in _tabSpecs.indexed)
                  Expanded(
                    child: Semantics(
                      label: spec.label,
                      selected: index == i,
                      button: true,
                      child: AnimatedContainer(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          color: index == i
                              ? context.glowColors.pastel(GlowPastel.peach)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () =>
                                ref
                                        .read(selectedTabIndexProvider.notifier)
                                        .state =
                                    i,
                            child: ExcludeSemantics(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 40,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AnimatedScale(
                                        scale: index == i ? 1.08 : 1,
                                        duration: duration,
                                        curve: Curves.easeOutCubic,
                                        child: Icon(
                                          spec.outlined,
                                          size: 20,
                                          color: index == i
                                              ? theme.colorScheme.onSurface
                                              : spec.main
                                              ? theme.colorScheme.primary
                                              : theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      Text(
                                        spec.label,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color:
                                                  theme.colorScheme.onSurface,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
