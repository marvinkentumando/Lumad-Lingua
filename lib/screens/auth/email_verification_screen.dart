import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../utils/constants.dart';
import '../../providers/localization_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/lumad_background.dart';

class EmailVerificationScreen extends ConsumerStatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  ConsumerState<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends ConsumerState<EmailVerificationScreen> {
  bool _isLoading = false;
  bool _isResending = false;

  void _resendEmail(String langCode) async {
    setState(() => _isResending = true);
    final success = await ref
        .read(authStateProvider.notifier)
        .sendEmailVerification();
    if (mounted) {
      setState(() => _isResending = false);
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Verification email sent successfully!'
                : 'Failed to send verification email. Please try again.',
          ),
          backgroundColor:
              success ? AppColors.semanticGreen : AppColors.semanticRed,
        ),
      );
    }
  }

  void _checkStatus(String langCode) async {
    setState(() => _isLoading = true);
    final isVerified = await ref
        .read(authStateProvider.notifier)
        .checkEmailVerified();
    if (mounted) {
      setState(() => _isLoading = false);
      if (isVerified) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email verified successfully!'),
            backgroundColor: AppColors.semanticGreen,
          ),
        );
        context.go('/home');
      } else {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Email is not verified yet. Please check your inbox and click the verification link.',
            ),
            backgroundColor: AppColors.semanticWarning,
          ),
        );
      }
    }
  }

  void _signOut() async {
    await ref.read(authStateProvider.notifier).logout();
    if (mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final langCode = ref.watch(localizationProvider);
    final userEmail = FirebaseAuth.instance.currentUser?.email ?? 'your email';

    return Scaffold(
      body: LumadBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: BrandCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.mark_email_unread_outlined,
                      size: 64,
                      color: AppColors.forest600,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Verify Your Email',
                      style: AppTypography.h1ExtraBold.copyWith(
                        color: AppColors.textColor(context),
                        fontSize: 24,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'We have sent a verification link to:\n$userEmail\n\nPlease verify your email address to access Lumad Lingua.',
                      style: AppTypography.body.copyWith(
                        color: AppColors.subtitleColor(context),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    BrandButton(
                      text: _isResending ? 'Sending...' : 'Resend Verification Email',
                      onPressed: _isResending ? null : () => _resendEmail(langCode),
                      type: BrandButtonType.secondary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    BrandButton(
                      text: _isLoading ? 'Checking...' : "I've Verified My Email",
                      onPressed: _isLoading ? null : () => _checkStatus(langCode),
                      type: BrandButtonType.primary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: _signOut,
                      child: Text(
                        'Sign Out / Use Different Account',
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.subtitleColor(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
