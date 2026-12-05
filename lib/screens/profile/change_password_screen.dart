import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../utils/constants.dart';
import '../../utils/validators.dart';
import '../../utils/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/localization_provider.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/lumad_background.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _isLoading = true);
      final currentPass = _currentPasswordController.text;
      final newPass = _newPasswordController.text;

      final success = await ref
          .read(authStateProvider.notifier)
          .updatePassword(currentPass, newPass);

      if (mounted) {
        setState(() => _isLoading = false);
        final langCode = ref.read(localizationProvider);

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(RegionalStrings.get(langCode, 'passwordUpdated')),
              backgroundColor: AppColors.semanticGreen,
            ),
          );
          context.pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                RegionalStrings.get(langCode, 'passwordUpdateFailed'),
              ),
              backgroundColor: AppColors.semanticRed,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          RegionalStrings.get(langCode, 'changePassword'),
          style: AppTypography.h2.copyWith(color: Colors.white),
        ),
        backgroundColor: AppColors.forest700,
        elevation: 0,
      ),
      body: LumadBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    RegionalStrings.get(langCode, 'changePassword'),
                    style: AppTypography.h1ExtraBold.copyWith(
                      color: AppColors.textColor(context),
                      fontSize: 26,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Enter your current password and a new secure password for your account.',
                    style: AppTypography.body.copyWith(
                      color: AppColors.subtitleColor(context),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  BrandCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Current Password
                        Text(
                          RegionalStrings.get(langCode, 'currentPassword'),
                          style: AppTypography.labelBold.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextFormField(
                          controller: _currentPasswordController,
                          obscureText: _obscureCurrent,
                          validator: AppValidators.validatePassword,
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.forest900,
                          ),
                          decoration: InputDecoration(
                            hintText: RegionalStrings.get(
                              langCode,
                              'passwordHint',
                            ),
                            hintStyle: AppTypography.body.copyWith(
                              color: AppColors.creamText3,
                            ),
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              color: AppColors.forest500,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureCurrent
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: AppColors.forest500,
                              ),
                              onPressed: () => setState(
                                () => _obscureCurrent = !_obscureCurrent,
                              ),
                            ),
                            filled: true,
                            fillColor: AppColors.creamSurface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.button,
                              ),
                              borderSide: const BorderSide(
                                color: AppColors.creamBorder,
                                width: 1.0,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.button,
                              ),
                              borderSide: const BorderSide(
                                color: AppColors.creamBorder,
                                width: 1.0,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.button,
                              ),
                              borderSide: const BorderSide(
                                color: AppColors.gold500,
                                width: 2.0,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // New Password
                        Text(
                          RegionalStrings.get(langCode, 'newPassword'),
                          style: AppTypography.labelBold.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextFormField(
                          controller: _newPasswordController,
                          obscureText: _obscureNew,
                          validator: AppValidators.validatePassword,
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.forest900,
                          ),
                          decoration: InputDecoration(
                            hintText: RegionalStrings.get(
                              langCode,
                              'passwordCreate',
                            ),
                            hintStyle: AppTypography.body.copyWith(
                              color: AppColors.creamText3,
                            ),
                            prefixIcon: const Icon(
                              Icons.lock_reset,
                              color: AppColors.forest500,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureNew
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: AppColors.forest500,
                              ),
                              onPressed: () =>
                                  setState(() => _obscureNew = !_obscureNew),
                            ),
                            filled: true,
                            fillColor: AppColors.creamSurface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.button,
                              ),
                              borderSide: const BorderSide(
                                color: AppColors.creamBorder,
                                width: 1.0,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.button,
                              ),
                              borderSide: const BorderSide(
                                color: AppColors.creamBorder,
                                width: 1.0,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.button,
                              ),
                              borderSide: const BorderSide(
                                color: AppColors.gold500,
                                width: 2.0,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Confirm Password
                        Text(
                          RegionalStrings.get(langCode, 'confirmPassword'),
                          style: AppTypography.labelBold.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirm,
                          validator: (val) =>
                              AppValidators.validateConfirmPassword(
                                val,
                                _newPasswordController.text,
                              ),
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.forest900,
                          ),
                          decoration: InputDecoration(
                            hintText: RegionalStrings.get(
                              langCode,
                              'confirmPasswordHint',
                            ),
                            hintStyle: AppTypography.body.copyWith(
                              color: AppColors.creamText3,
                            ),
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              color: AppColors.forest500,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: AppColors.forest500,
                              ),
                              onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                            ),
                            filled: true,
                            fillColor: AppColors.creamSurface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.button,
                              ),
                              borderSide: const BorderSide(
                                color: AppColors.creamBorder,
                                width: 1.0,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.button,
                              ),
                              borderSide: const BorderSide(
                                color: AppColors.creamBorder,
                                width: 1.0,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.button,
                              ),
                              borderSide: const BorderSide(
                                color: AppColors.gold500,
                                width: 2.0,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        BrandButton(
                          text: RegionalStrings.get(langCode, 'changePassword'),
                          type: BrandButtonType.gold,
                          isLoading: _isLoading,
                          onPressed: _submit,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
