import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/industrial_card.dart';
import '../../../shared/widgets/server_settings_sheet.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/profile_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _editing = false;
  bool _saved = false;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _startEdit(String name, String email, String phone) {
    _nameCtrl.text = name;
    _emailCtrl.text = email;
    _phoneCtrl.text = phone;
    setState(() => _editing = true);
  }

  void _saveEdit() {
    ref.read(profileDataProvider.notifier).updateLocalProfile(
          fullName: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
        );
    setState(() {
      _editing = false;
      _saved = true;
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _saved = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileDataProvider);

    return RefreshIndicator(
      color: AppColors.red,
      backgroundColor: AppColors.surface,
      onRefresh: () => ref.read(profileDataProvider.notifier).refresh(),
      child: profileAsync.when(
        loading: () => ListView(
          children: const [
            SizedBox(height: 160),
            Center(child: CircularProgressIndicator(color: AppColors.red)),
          ],
        ),
        error: (_, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const ErrorBanner(message: 'Failed to load profile.'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => ref.read(profileDataProvider.notifier).refresh(),
              child: const Text('RETRY'),
            ),
          ],
        ),
        data: (data) {
          final p = data.profile;
          final m = data.membership;
          final initial =
              p.fullName.isNotEmpty ? p.fullName[0].toUpperCase() : 'M';

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              Text('MY PROFILE', style: AppText.pageTitle),
              const SizedBox(height: 20),

              // ── Profile Card ──
              IndustrialCard(
                crimsonAccentBar: true,
                backgroundGradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.surface, Color(0xFF151515)],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [AppColors.redBg, AppColors.borderRed],
                            ),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: AppColors.red),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            initial,
                            style: AppText.display(
                              size: 30,
                              weight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.fullName.toUpperCase(),
                                style: AppText.display(
                                  size: 24,
                                  weight: FontWeight.w800,
                                  height: 1.05,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '@${p.username}',
                                style: AppText.mono(
                                  size: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              StatusBadge(
                                text: p.isActive ? 'ACTIVE MEMBER' : 'INACTIVE',
                                color: p.isActive
                                    ? AppColors.success
                                    : AppColors.red,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: _editing
                          ? ElevatedButton(
                              onPressed: _saveEdit,
                              child: const Text('SAVE CHANGES'),
                            )
                          : OutlinedButton(
                              onPressed: () => _startEdit(
                                p.fullName,
                                p.email,
                                p.phone ?? '',
                              ),
                              child: const Text('EDIT PROFILE'),
                            ),
                    ),
                    if (_saved) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          '✓ PROFILE UPDATED SUCCESSFULLY',
                          style: AppText.body(
                            size: 12,
                            weight: FontWeight.w600,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    _ProfileField(
                      label: 'FULL NAME',
                      value: p.fullName,
                      editing: _editing,
                      controller: _nameCtrl,
                    ),
                    const SizedBox(height: 14),
                    _ProfileField(
                      label: 'EMAIL ADDRESS',
                      value: p.email,
                      editing: _editing,
                      controller: _emailCtrl,
                    ),
                    const SizedBox(height: 14),
                    _ProfileField(
                      label: 'PHONE NUMBER',
                      value: (p.phone != null && p.phone!.isNotEmpty)
                          ? p.phone!
                          : '--',
                      editing: _editing,
                      controller: _phoneCtrl,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Active Membership Plan Card ──
              IndustrialCard(
                borderColor: AppColors.borderRed,
                backgroundGradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.surface, AppColors.redBg],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ACTIVE PLAN', style: AppText.label),
                    const SizedBox(height: 18),
                    if (m == null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            'NO ACTIVE MEMBERSHIP',
                            style: AppText.mono(
                              size: 13,
                              color: AppColors.textDim,
                            ),
                          ),
                        ),
                      )
                    else ...[
                      _PlanRow(
                        label: 'PLAN TYPE',
                        value: m.planName.toUpperCase(),
                        isDisplay: true,
                      ),
                      const SizedBox(height: 12),
                      _PlanRow(
                        label: 'EXPIRES',
                        value: m.endDate,
                      ),
                      const SizedBox(height: 12),
                      _PlanRow(
                        label: 'DAYS LEFT',
                        value: '${m.daysLeft}',
                        valueColor: m.daysLeft < 10
                            ? AppColors.red
                            : AppColors.success,
                      ),
                      const SizedBox(height: 12),
                      _PlanRow(
                        label: 'STATUS',
                        value: m.status.toUpperCase(),
                        valueColor: AppColors.success,
                        isDisplay: true,
                      ),
                      if (m.amountPaid != null) ...[
                        const Divider(height: 26, color: Color(0x14FFFFFF)),
                        _PlanRow(
                          label: 'AMOUNT PAID',
                          value:
                              '₹${NumberFormat('#,##0.##', 'en_IN').format(m.amountPaid)}',
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Recent Announcements ──
              if (data.announcements.isNotEmpty) ...[
                IndustrialCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        decoration: const BoxDecoration(
                          color: Color(0x06FFFFFF),
                          border: Border(
                            bottom: BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: Text(
                          'RECENT ANNOUNCEMENTS',
                          style: AppText.label,
                        ),
                      ),
                      for (var i = 0;
                          i < data.announcements.take(3).length;
                          i++) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: i <
                                    data.announcements.take(3).length - 1
                                ? const Border(
                                    bottom: BorderSide(color: AppColors.border),
                                  )
                                : null,
                          ),
                          child: Container(
                            padding: const EdgeInsets.only(left: 12),
                            decoration: const BoxDecoration(
                              border: Border(
                                left: BorderSide(
                                  color: AppColors.red,
                                  width: 3,
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data.announcements[i].title,
                                  style: AppText.display(
                                    size: 16,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  data.announcements[i].body,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(
                                    size: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // ── App Settings & Logout ──
              OutlinedButton.icon(
                onPressed: () => showServerSettingsSheet(context, ref),
                icon: const Icon(Icons.dns_outlined, size: 17),
                label: const Text('SERVER URL SETTINGS'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.red,
                  side: const BorderSide(color: AppColors.borderRed),
                ),
                onPressed: () => ref.read(authProvider.notifier).logout(),
                icon: const Icon(Icons.logout, size: 17),
                label: const Text('LOGOUT'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  final String label;
  final String value;
  final bool editing;
  final TextEditingController controller;

  const _ProfileField({
    required this.label,
    required this.value,
    required this.editing,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label.copyWith(fontSize: 10)),
        const SizedBox(height: 6),
        if (editing)
          TextField(
            controller: controller,
            style: AppText.body(size: 14),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: AppColors.surfaceDark,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              value,
              style: AppText.body(size: 15, weight: FontWeight.w500),
            ),
          ),
      ],
    );
  }
}

class _PlanRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool isDisplay;

  const _PlanRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
    this.isDisplay = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppText.label.copyWith(fontSize: 11)),
        Text(
          value,
          style: isDisplay
              ? AppText.display(
                  size: 19,
                  weight: FontWeight.w700,
                  color: valueColor,
                )
              : AppText.mono(
                  size: 16,
                  weight: FontWeight.w600,
                  color: valueColor,
                ),
        ),
      ],
    );
  }
}
