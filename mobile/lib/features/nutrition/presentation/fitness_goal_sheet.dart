import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../data/nutrition_models.dart';

Future<void> showFitnessGoalSheet({
  required BuildContext context,
  required FitnessProfileModel? currentProfile,
  required Future<void> Function(FitnessProfileModel) onSave,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _FitnessGoalSheet(
      currentProfile: currentProfile,
      onSave: onSave,
    ),
  );
}

class _FitnessGoalSheet extends StatefulWidget {
  final FitnessProfileModel? currentProfile;
  final Future<void> Function(FitnessProfileModel) onSave;

  const _FitnessGoalSheet({
    required this.currentProfile,
    required this.onSave,
  });

  @override
  State<_FitnessGoalSheet> createState() => _FitnessGoalSheetState();
}

class _FitnessGoalSheetState extends State<_FitnessGoalSheet> {
  late final TextEditingController _ageCtrl;
  late final TextEditingController _heightCtrl;
  late String _gender;
  late String _activityLevel;
  late String _goalType;
  bool _saving = false;

  static const _activityOptions = [
    ('sedentary', 'Sedentary (desk job)'),
    ('light', 'Light (1-3 days/week)'),
    ('moderate', 'Moderate (3-5 days/week)'),
    ('active', 'Active (6-7 days/week)'),
    ('very_active', 'Very Active (2x/day)'),
  ];

  @override
  void initState() {
    super.initState();
    final fp = widget.currentProfile;
    _ageCtrl = TextEditingController(text: (fp?.age ?? 25).toString());
    _heightCtrl = TextEditingController(
      text: ((fp?.heightCm ?? 170).round()).toString(),
    );
    _gender = fp?.gender ?? 'male';
    _activityLevel = fp?.activityLevel ?? 'moderate';
    _goalType = fp?.goalType ?? 'maintenance';
  }

  @override
  void dispose() {
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      final age = int.tryParse(_ageCtrl.text.trim()) ?? 25;
      final height = double.tryParse(_heightCtrl.text.trim()) ?? 170;
      await widget.onSave(
        FitnessProfileModel(
          age: age,
          heightCm: height,
          gender: _gender,
          activityLevel: _activityLevel,
          goalType: _goalType,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'FITNESS GOAL',
              style: AppText.display(size: 22, weight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Set your body data to auto-calculate daily calorie and macro targets using the Mifflin-St Jeor formula.',
              style: AppText.body(size: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('AGE', style: AppText.label),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _ageCtrl,
                        keyboardType: TextInputType.number,
                        style: AppText.mono(size: 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('HEIGHT (CM)', style: AppText.label),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _heightCtrl,
                        keyboardType: TextInputType.number,
                        style: AppText.mono(size: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('GENDER', style: AppText.label),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final g in ['male', 'female']) ...[
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _gender = g),
                      borderRadius: BorderRadius.circular(3),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _gender == g
                              ? AppColors.red
                              : AppColors.elevated,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          g.toUpperCase(),
                          style: AppText.body(
                            size: 12,
                            weight: FontWeight.w700,
                            color: _gender == g
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (g == 'male') const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Text('ACTIVITY LEVEL', style: AppText.label),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _activityOptions.any((o) => o.$1 == _activityLevel)
                  ? _activityLevel
                  : 'moderate',
              dropdownColor: AppColors.elevated,
              style: AppText.body(size: 14),
              items: _activityOptions
                  .map(
                    (o) => DropdownMenuItem<String>(
                      value: o.$1,
                      child: Text(o.$2),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _activityLevel = v);
              },
            ),
            const SizedBox(height: 16),
            Text('GOAL', style: AppText.label),
            const SizedBox(height: 6),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 3.4,
              children: NutritionGoals.goalLabels.entries.map((e) {
                final selected = _goalType == e.key;
                return InkWell(
                  onTap: () => setState(() => _goalType = e.key),
                  borderRadius: BorderRadius.circular(3),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.red : AppColors.elevated,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      e.value,
                      style: AppText.body(
                        size: 11,
                        weight: FontWeight.w700,
                        color: selected
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('CANCEL'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    child: Text(_saving ? 'SAVING...' : 'SAVE GOAL'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
