import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../data/food_database.dart';
import '../data/nutrition_models.dart';

Future<void> showFoodPickerSheet({
  required BuildContext context,
  required ValueChanged<List<LoggedFoodEntry>> onAdd,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _FoodPickerSheet(onAdd: onAdd),
  );
}

class _FoodPickerSheet extends StatefulWidget {
  final ValueChanged<List<LoggedFoodEntry>> onAdd;

  const _FoodPickerSheet({required this.onAdd});

  @override
  State<_FoodPickerSheet> createState() => _FoodPickerSheetState();
}

class _FoodPickerSheetState extends State<_FoodPickerSheet> {
  String _selectedMeal = 'BREAKFAST';
  String _search = '';
  final Map<int, ({FoodItem food, double qty, TextEditingController ctrl})>
      _selected = {};

  @override
  void dispose() {
    for (final s in _selected.values) {
      s.ctrl.dispose();
    }
    super.dispose();
  }

  void _toggleFood(FoodItem food) {
    setState(() {
      if (_selected.containsKey(food.id)) {
        _selected[food.id]!.ctrl.dispose();
        _selected.remove(food.id);
      } else {
        final defaultQty = food.isDirectServing ? 1.0 : 100.0;
        _selected[food.id] = (
          food: food,
          qty: defaultQty,
          ctrl: TextEditingController(
            text: defaultQty == defaultQty.roundToDouble()
                ? defaultQty.toInt().toString()
                : defaultQty.toString(),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = FoodDatabase.items
        .where((f) => f.name.toLowerCase().contains(_search.toLowerCase()))
        .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'LOG FOOD',
                      style: AppText.display(size: 22, weight: FontWeight.w800),
                    ),
                    Text(
                      '${_selected.length} SELECTED',
                      style: AppText.mono(
                        size: 11,
                        color: _selected.isNotEmpty
                            ? AppColors.red
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppColors.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 4.0,
                  children: [
                    for (final m in FoodDatabase.meals)
                      InkWell(
                        onTap: () => setState(() => _selectedMeal = m),
                        borderRadius: BorderRadius.circular(3),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _selectedMeal == m
                                ? AppColors.red
                                : AppColors.elevated,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            m,
                            style: AppText.body(
                              size: 11,
                              weight: FontWeight.w700,
                              color: _selectedMeal == m
                                  ? Colors.white
                                  : AppColors.textSecondary,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  style: AppText.body(size: 14),
                  decoration: const InputDecoration(
                    hintText: 'Search food (e.g. Roti, Paneer, Chicken)...',
                    prefixIcon: Icon(
                      Icons.search,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, i) {
                    final f = filtered[i];
                    final sel = _selected[f.id];
                    final isSelected = sel != null;
                    return InkWell(
                      onTap: () => _toggleFood(f),
                      borderRadius: BorderRadius.circular(3),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.red.withValues(alpha: 0.08)
                              : AppColors.elevated,
                          borderRadius: BorderRadius.circular(3),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.red
                                : Colors.transparent,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    f.name,
                                    style: AppText.body(
                                      size: 13,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${f.cal.round()} KCAL / P:${f.protein} C:${f.carbs} F:${f.fat}',
                                    style: AppText.mono(
                                      size: 11,
                                      color: AppColors.textDim,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isSelected) ...[
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 64,
                                child: TextField(
                                  controller: sel.ctrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  style: AppText.mono(size: 12),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 8,
                                    ),
                                  ),
                                  onChanged: (val) {
                                    final parsed = double.tryParse(val);
                                    if (parsed != null && parsed > 0) {
                                      _selected[f.id] = (
                                        food: sel.food,
                                        qty: parsed,
                                        ctrl: sel.ctrl,
                                      );
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                f.isDirectServing ? 'SRV' : 'G',
                                style: AppText.mono(
                                  size: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('CANCEL'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _selected.isEmpty
                            ? null
                            : () {
                                final entries = _selected.values.map((s) {
                                  final qty =
                                      double.tryParse(s.ctrl.text.trim()) ??
                                          s.qty;
                                  return LoggedFoodEntry(
                                    food: s.food,
                                    meal: _selectedMeal,
                                    qty: qty > 0 ? qty : 1,
                                  );
                                }).toList();
                                widget.onAdd(entries);
                                Navigator.of(context).pop();
                              },
                        child: Text('ADD TO $_selectedMeal'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
