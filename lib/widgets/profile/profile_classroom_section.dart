import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../utils/constants.dart';
import '../../widgets/common/brand_button.dart';

class ProfileClassroomSection extends ConsumerWidget {
  final TextEditingController joinCodeController;
  final bool isJoining;
  final String? errorMessage;
  final VoidCallback onJoinPressed;

  const ProfileClassroomSection({
    super.key,
    required this.joinCodeController,
    required this.isJoining,
    required this.errorMessage,
    required this.onJoinPressed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.school, color: AppColors.forest500, size: 24),
            const SizedBox(width: 8),
            Text(
              'Join Classroom',
              style: AppTypography.h3.copyWith(
                color: AppColors.textColor(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Enter the 6-character classroom code provided by your teacher.',
          style: AppTypography.body.copyWith(
            color: AppColors.subtitleColor(context),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: joinCodeController,
          textCapitalization: TextCapitalization.characters,
          maxLength: 6,
          decoration: InputDecoration(
            labelText: 'Class Code',
            hintText: 'e.g. MSK101',
            errorText: errorMessage,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: BrandButton(
            text: isJoining ? 'Joining...' : 'Join Class',
            type: BrandButtonType.primary,
            onPressed: isJoining ? null : onJoinPressed,
          ),
        ),
      ],
    );
  }
}
