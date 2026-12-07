import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/body_metrics/presentation/body_metrics_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/nutrition/presentation/nutrition_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/workouts/presentation/workout_overview_screen.dart';
import 'server_settings_sheet.dart';

class SelectedTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) {
    state = index;
  }
}

final selectedTabProvider = NotifierProvider<SelectedTabNotifier, int>(
  SelectedTabNotifier.new,
);

class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  static const _screens = [
    DashboardScreen(),
    WorkoutOverviewScreen(),
    NutritionScreen(),
    BodyMetricsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(selectedTabProvider);
    final auth = ref.watch(authProvider);
    final initial =
        (auth.username != null && auth.username!.isNotEmpty)
            ? auth.username![0].toUpperCase()
            : 'M';

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('FITX PRO'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: InkWell(
              onTap: () => _showQuickProfileSheet(context, ref, auth.username ?? 'Member', initial),
              borderRadius: BorderRadius.circular(4),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.elevated,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: const Color(0xFF2A2A2A)),
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: AppText.display(
                    size: 16,
                    weight: FontWeight.w700,
                    color: AppColors.red,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _NavItem(
                  icon: Icons.dashboard_outlined,
                  activeIcon: Icons.dashboard,
                  label: 'HOME',
                  selected: currentIndex == 0,
                  onTap: () => ref.read(selectedTabProvider.notifier).select(0),
                ),
                _NavItem(
                  icon: Icons.fitness_center_outlined,
                  activeIcon: Icons.fitness_center,
                  label: 'WORKOUTS',
                  selected: currentIndex == 1,
                  onTap: () => ref.read(selectedTabProvider.notifier).select(1),
                ),
                _NavItem(
                  icon: Icons.restaurant_outlined,
                  activeIcon: Icons.restaurant,
                  label: 'NUTRITION',
                  selected: currentIndex == 2,
                  onTap: () => ref.read(selectedTabProvider.notifier).select(2),
                ),
                _NavItem(
                  icon: Icons.show_chart,
                  activeIcon: Icons.show_chart,
                  label: 'METRICS',
                  selected: currentIndex == 3,
                  onTap: () => ref.read(selectedTabProvider.notifier).select(3),
                ),
                _NavItem(
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                  label: 'PROFILE',
                  selected: currentIndex == 4,
                  onTap: () => ref.read(selectedTabProvider.notifier).select(4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showQuickProfileSheet(
    BuildContext context,
    WidgetRef ref,
    String username,
    String initial,
  ) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.elevated,
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(color: AppColors.red),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: AppText.display(
                        size: 20,
                        weight: FontWeight.w700,
                        color: AppColors.red,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          username,
                          style: AppText.body(
                            size: 16,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'MEMBER',
                          style: AppText.body(
                            size: 11,
                            color: AppColors.textMuted,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    showServerSettingsSheet(context, ref);
                  },
                  icon: const Icon(Icons.dns_outlined, size: 16),
                  label: const Text('SERVER URL SETTINGS'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.red,
                    side: const BorderSide(color: AppColors.borderRed),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    ref.read(authProvider.notifier).logout();
                  },
                  icon: const Icon(Icons.logout, size: 16),
                  label: const Text('LOGOUT'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.red : AppColors.textDim;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : icon, size: 21, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                size: 10,
                weight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
