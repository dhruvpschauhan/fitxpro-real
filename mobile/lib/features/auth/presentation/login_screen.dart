import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/industrial_card.dart';
import '../../../shared/widgets/server_settings_sheet.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await ref.read(authProvider.notifier).login(
          _usernameController.text.trim(),
          _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          // Subtle crimson radial accent glow in background
          Positioned(
            top: -120,
            right: -120,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.red.withValues(alpha: 0.14),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    tooltip: 'Server Settings',
                    onPressed: () => showServerSettingsSheet(context, ref),
                    icon: const Icon(
                      Icons.dns_outlined,
                      color: AppColors.textMuted,
                      size: 20,
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 380),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'FITX PRO',
                                textAlign: TextAlign.center,
                                style: AppText.display(
                                  size: 56,
                                  weight: FontWeight.w800,
                                  color: AppColors.red,
                                  letterSpacing: 0.08,
                                  height: 1.0,
                                ).copyWith(
                                  shadows: [
                                    Shadow(
                                      color:
                                          AppColors.red.withValues(alpha: 0.35),
                                      blurRadius: 24,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'GYM MANAGEMENT SYSTEM',
                                textAlign: TextAlign.center,
                                style: AppText.body(
                                  size: 12,
                                  weight: FontWeight.w500,
                                  color: AppColors.textMuted,
                                  letterSpacing: 1.8,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Center(
                                child: StatusBadge(
                                  text: 'MEMBER APP',
                                  color: AppColors.textSecondary,
                                  backgroundColor: AppColors.surface,
                                  borderColor: AppColors.borderStrong,
                                ),
                              ),
                              const SizedBox(height: 40),
                              if (authState.error != null) ...[
                                ErrorBanner(message: authState.error!),
                                const SizedBox(height: 20),
                              ],
                              Text('USERNAME', style: AppText.label),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _usernameController,
                                style: AppText.body(size: 15),
                                textInputAction: TextInputAction.next,
                                autocorrect: false,
                                decoration: const InputDecoration(
                                  hintText: 'Enter member username',
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Username is required'
                                        : null,
                              ),
                              const SizedBox(height: 20),
                              Text('PASSWORD', style: AppText.label),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                style: AppText.body(size: 15),
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  hintText: 'Enter password',
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      size: 20,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                validator: (v) => (v == null || v.isEmpty)
                                    ? 'Password is required'
                                    : null,
                              ),
                              const SizedBox(height: 28),
                              ElevatedButton(
                                onPressed:
                                    authState.isLoading ? null : _submit,
                                child: Text(
                                  authState.isLoading
                                      ? 'SIGNING IN...'
                                      : 'SIGN IN',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
