import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/api_config.dart';
import '../../core/theme/app_theme.dart';

Future<void> showServerSettingsSheet(BuildContext context, WidgetRef ref) async {
  final current = ref.read(apiBaseUrlProvider);
  final controller = TextEditingController(text: current);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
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
              'BACKEND SERVER URL',
              style: AppText.display(size: 20, weight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Default: https://fitxpro-real-backend.onrender.com/api/v1\nLocal emulator: http://10.0.2.2:8000/api/v1',
              style: AppText.body(size: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            Text('API BASE URL', style: AppText.label),
            const SizedBox(height: 6),
            TextField(
              controller: controller,
              style: AppText.mono(size: 13),
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                hintText: 'https://fitxpro-real-backend.onrender.com/api/v1',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton(
                  onPressed: () async {
                    final def =
                        await ref.read(apiBaseUrlProvider.notifier).resetToDefault();
                    controller.text = def;
                  },
                  child: Text(
                    'RESET DEFAULT',
                    style: AppText.display(
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'CANCEL',
                    style: AppText.display(
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () async {
                    await ref
                        .read(apiBaseUrlProvider.notifier)
                        .updateAndPersist(controller.text);
                    if (ctx.mounted) {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Server URL updated to ${ref.read(apiBaseUrlProvider)}',
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('SAVE'),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
