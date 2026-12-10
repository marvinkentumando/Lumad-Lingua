import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../utils/constants.dart';
import '../../models/user_model.dart';
import '../../models/route_args.dart';
import '../../providers/auth_provider.dart';
import '../../providers/progress_provider.dart';
import '../../providers/classroom_provider.dart';
import '../../providers/notification_history_provider.dart';
import '../../providers/localization_provider.dart';
import '../../utils/app_localizations.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/lumad_top_navbar.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/guest_lock_dialog.dart';
import '../../widgets/common/lumad_skeleton.dart';
import '../gamification/streak_dashboard_screen.dart';
import '../gamification/xp_dashboard_screen.dart';

ImageProvider? getAvatarImage(String? url) {
  if (url == null || url.isEmpty) return null;
  if (url.startsWith('http://') ||
      url.startsWith('https://') ||
      url.startsWith('blob:')) {
    return NetworkImage(url);
  }
  if (url.startsWith('assets/')) return AssetImage(url);
  if (!kIsWeb) {
    try {
      final file = File(url);
      if (file.existsSync()) {
        return FileImage(file);
      }
    } catch (_) {}
  }
  return null;
}

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _joinCodeController = TextEditingController();
  bool _isJoining = false;
  String? _errorMessage;

  @override
  void dispose() {
    _joinCodeController.dispose();
    super.dispose();
  }

  void _showJoinClassroomModal(BuildContext context) {
    _joinCodeController.clear();
    setState(() {
      _errorMessage = null;
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.modal),
        ),
      ),
      builder: (bottomSheetContext) {
        final langCode = ref.watch(localizationProvider);
        return StatefulBuilder(
          builder: (bottomSheetContext, setModalState) => Padding(
            padding: EdgeInsets.only(
              left: AppSpacing.md,
              right: AppSpacing.md,
              top: AppSpacing.md,
              bottom:
                  MediaQuery.of(bottomSheetContext).viewInsets.bottom +
                  AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  RegionalStrings.get(langCode, 'joinClassroom'),
                  style: AppTypography.h2.copyWith(
                    color: AppColors.headerColor(bottomSheetContext),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  RegionalStrings.get(langCode, 'enterClassCode'),
                  style: AppTypography.body.copyWith(
                    color: AppColors.subtitleColor(bottomSheetContext),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _joinCodeController,
                  textCapitalization: TextCapitalization.characters,
                  style: AppTypography.mono.copyWith(
                    color: AppColors.creamText,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    hintText: 'CLASS-CODE',
                    hintStyle: AppTypography.mono.copyWith(
                      color: AppColors.creamText3,
                    ),
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: AppColors.semanticRed,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                BrandButton(
                  text: RegionalStrings.get(langCode, 'submitCode'),
                  type: BrandButtonType.gold,
                  isLoading: _isJoining,
                  onPressed: () async {
                    final code = _joinCodeController.text.trim();
                    if (code.isEmpty) {
                      setModalState(
                        () => _errorMessage = RegionalStrings.get(
                          langCode,
                          'enterValidCode',
                        ),
                      );
                      return;
                    }
                    setModalState(() => _isJoining = true);
                    try {
                      final service = ref.read(classroomServiceProvider);
                      final result = await service.joinClassroomByCode(code);
                      ref
                          .read(notificationHistoryProvider.notifier)
                          .addSystemNotification(
                            title: 'Joined Classroom! 🏫',
                            message:
                                'Welcome to "${result['name'] ?? 'Classroom'}"! Track class activities and leaderboard rank.',
                            route: '/classroom/dashboard',
                          );
                      if (bottomSheetContext.mounted && context.mounted) {
                        Navigator.of(bottomSheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Successfully joined "${result['name'] ?? 'Classroom'}"!',
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      setModalState(() {
                        _isJoining = false;
                        _errorMessage = e.toString().replaceFirst(
                          'Exception: ',
                          '',
                        );
                      });
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEditProfileOptionsModal(
    BuildContext context,
    String currentName,
    String? currentAvatarUrl,
  ) {
    final user = ref.read(authStateProvider).value;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.modal),
        ),
      ),
      builder: (modalContext) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              RegionalStrings.get(
                ref.watch(localizationProvider),
                'editProfileOptions',
              ),
              style: AppTypography.h3.copyWith(
                color: AppColors.headerColor(context),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ListTile(
              leading: const Icon(Icons.edit, color: AppColors.gold500),
              title: Text(
                RegionalStrings.get(
                  ref.watch(localizationProvider),
                  'editDisplayName',
                ),
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColors.textColor(context),
                ),
              ),
              subtitle: Text(
                currentName,
                style: AppTypography.caption.copyWith(
                  color: AppColors.subtitleColor(context),
                ),
              ),
              onTap: () {
                Navigator.pop(modalContext);
                _showEditProfileDialog(currentName);
              },
            ),
            Divider(
              color: AppColors.subtitleColor(context).withValues(alpha: 0.2),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppColors.gold500),
              title: Text(
                RegionalStrings.get(
                  ref.watch(localizationProvider),
                  'changeProfilePicture',
                ),
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColors.textColor(context),
                ),
              ),
              subtitle: Text(
                'Upload or select avatar image',
                style: AppTypography.caption.copyWith(
                  color: AppColors.subtitleColor(context),
                ),
              ),
              onTap: () {
                Navigator.pop(modalContext);
                _showEditAvatarDialog(currentAvatarUrl);
              },
            ),
            if (user != null) ...[
              Divider(
                color: AppColors.subtitleColor(context).withValues(alpha: 0.2),
              ),
              ListTile(
                leading: const Icon(
                  Icons.filter_vintage,
                  color: AppColors.gold500,
                ),
                title: Text(
                  RegionalStrings.get(
                    ref.watch(localizationProvider),
                    'equipFrameAndBadges',
                  ),
                  style: AppTypography.bodyLarge.copyWith(
                    color: AppColors.textColor(context),
                  ),
                ),
                subtitle: Text(
                  'Manage unlocked frames & weaving badges',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.subtitleColor(context),
                  ),
                ),
                onTap: () {
                  Navigator.pop(modalContext);
                  _showEquipFrameDialog(user);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showEquipFrameDialog(UserModel user) {
    final availableFrames = [
      {'id': 'frame_golden_weave', 'name': 'Golden Ancestral Weave Frame'},
      {'id': 'frame_datu_crest', 'name': 'Datu Tribal Crest Border'},
      {'id': 'frame_dagmay_woven', 'name': 'Dagmay Woven Regalia'},
      {
        'id': 'frame_paratina_silver',
        'name': 'Paratina Silver Chest Disc Frame',
      },
      {'id': 'frame_gimbal_drum', 'name': 'Gimbal Deerskin Drum Frame'},
      {'id': 'frame_davao_gold', 'name': 'Davao de Oro Gold Valley Frame'},
      {'id': 'frame_agong_bronze', 'name': 'Agong Bronze Ceremonial Gong'},
      {'id': 'frame_bangkaw_spear', 'name': 'Bangkaw Spear & Shield'},
      {'id': 'frame_kagikit_boat', 'name': 'Kagikit Royal Ancestral Boat'},
      {'id': 'badge_inabal_weave', 'name': 'Inabal Weave Pin 🧵'},
      {'id': 'badge_dagmay_pattern', 'name': 'Dagmay Pattern Badge 🪡'},
      {'id': 'badge_kudlong_lute', 'name': 'Kudlong Boat Lute Pin 🪕'},
      {
        'id': 'badge_badtadj_embroidered',
        'name': 'Badtadj Embroidered Top Badge 🧶',
      },
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.forest800,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Text(
          'Equip Frame & Badges',
          style: AppTypography.h3.copyWith(color: Colors.white),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(
                  'Default (No Frame)',
                  style: AppTypography.bodyLarge.copyWith(color: Colors.white),
                ),
                trailing: user.equippedFrame == null
                    ? const Icon(Icons.check, color: AppColors.gold500)
                    : null,
                onTap: () async {
                  await ref.read(authStateProvider.notifier).equipFrame(null);
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
              const Divider(color: AppColors.forest700),
              ...availableFrames.map((frame) {
                final isOwned = user.inventory.contains(frame['id']);
                final isEquipped = user.equippedFrame == frame['id'];
                return ListTile(
                  title: Text(
                    frame['name']!,
                    style: AppTypography.bodyLarge.copyWith(
                      color: isOwned
                          ? Colors.white
                          : AppColors.creamBorder.withValues(alpha: 0.5),
                    ),
                  ),
                  subtitle: Text(
                    isOwned ? 'Unlocked' : 'Locked (Purchase in Crystal Shop)',
                    style: AppTypography.caption.copyWith(
                      color: isOwned
                          ? AppColors.gold400
                          : AppColors.semanticRed.withValues(alpha: 0.8),
                    ),
                  ),
                  trailing: isEquipped
                      ? const Icon(Icons.check_circle, color: AppColors.gold500)
                      : isOwned
                      ? const Text(
                          'Equip',
                          style: TextStyle(
                            color: AppColors.gold500,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : const Icon(
                          Icons.lock,
                          size: 16,
                          color: AppColors.creamBorder,
                        ),
                  onTap: isOwned
                      ? () async {
                          await ref
                              .read(authStateProvider.notifier)
                              .equipFrame(frame['id']);
                          if (context.mounted) Navigator.of(context).pop();
                        }
                      : () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Purchase this frame in the Crystal Shop first!',
                              ),
                            ),
                          );
                        },
                );
              }),
            ],
          ),
        ),
        actions: [
          BrandButton(
            text: 'Close',
            type: BrandButtonType.primary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog(String currentName) {
    final nameController = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit Profile Name', style: AppTypography.h3),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(labelText: 'Display Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          BrandButton(
            text: 'Save',
            type: BrandButtonType.primary,
            onPressed: () async {
              final newName = nameController.text.trim();
              if (newName.isNotEmpty) {
                final user = ref.read(authStateProvider).value;
                if (user != null) {
                  final updated = user.copyWith(name: newName);
                  await ref
                      .read(authStateProvider.notifier)
                      .updateUser(updated);
                }
              }
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  void _showEditAvatarDialog(String? currentAvatarUrl) {
    final avatarController = TextEditingController(
      text: currentAvatarUrl ?? '',
    );
    final List<String> characterAssets = [
      'assets/images/lumad_character.png',
      'assets/images/lumad_character (1).png',
      'assets/images/lumad_character (2).png',
      'assets/images/lumad_character (3).png',
      'assets/images/lumad_character (4).png',
      'assets/images/lumad_character (5).png',
    ];
    bool isSaving = false;
    Uint8List? pickedBytes;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(
            'Profile Photo & Lumad Characters',
            style: AppTypography.h3,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select pre-made Lumad Character:',
                  style: AppTypography.labelBold,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 180,
                  width: 300,
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemCount: characterAssets.length,
                    itemBuilder: (context, index) {
                      final assetPath = characterAssets[index];
                      final isSelected = avatarController.text == assetPath;
                      return GestureDetector(
                        onTap: isSaving
                            ? null
                            : () {
                                setDialogState(() {
                                  avatarController.text = assetPath;
                                  pickedBytes = null;
                                });
                              },
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.gold500
                                  : Colors.transparent,
                              width: 3,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: Image.asset(
                              assetPath,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(Icons.person, size: 32),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: isSaving
                        ? null
                        : () async {
                            try {
                              final picker = ImagePicker();
                              final image = await picker.pickImage(
                                source: ImageSource.gallery,
                                maxWidth: 1024,
                                maxHeight: 1024,
                                imageQuality: 85,
                              );
                              if (image != null) {
                                final bytes = await image.readAsBytes();
                                setDialogState(() {
                                  pickedBytes = bytes;
                                  avatarController.text = image.path;
                                });
                              }
                            } catch (e) {
                              if (dialogContext.mounted) {
                                ScaffoldMessenger.of(dialogContext).showSnackBar(
                                  SnackBar(
                                    content: Text('Failed to select photo: $e'),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                              }
                            }
                          },
                    icon: const Icon(
                      Icons.photo_library,
                      color: AppColors.gold500,
                    ),
                    label: const Text('Upload Image from Gallery'),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.gold500),
                    ),
                  ),
                ),
                if (avatarController.text.isNotEmpty &&
                    !characterAssets.contains(avatarController.text) &&
                    !avatarController.text.startsWith('assets/')) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Selected file: ${avatarController.text.split('/').last}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.gold400,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            BrandButton(
              text: isSaving ? 'Saving...' : 'Save Photo',
              type: BrandButtonType.primary,
              onPressed: isSaving
                  ? null
                  : () async {
                      setDialogState(() {
                        isSaving = true;
                      });

                      String newUrl = avatarController.text.trim();
                      final user = ref.read(authStateProvider).value;
                      bool isCloudUploaded = false;

                      if (user != null &&
                          newUrl.isNotEmpty &&
                          !newUrl.startsWith('assets/') &&
                          !newUrl.startsWith('http')) {
                        try {
                          SupabaseClient? client;
                          try {
                            client = Supabase.instance.client;
                          } catch (_) {}

                          final ext = newUrl.contains('.')
                              ? newUrl.split('.').last
                              : 'jpg';
                          final fileName =
                              '${user.id}_avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';
                          const bucketName = 'images';

                          if (kIsWeb) {
                            if (pickedBytes != null && client != null) {
                              await client.storage
                                  .from(bucketName)
                                  .uploadBinary(
                                    fileName,
                                    pickedBytes!,
                                    fileOptions:
                                        const FileOptions(upsert: true),
                                  );
                              final publicUrl = client.storage
                                  .from(bucketName)
                                  .getPublicUrl(fileName);
                              if (publicUrl.isNotEmpty) {
                                newUrl = publicUrl;
                                isCloudUploaded = true;
                              }
                            }
                          } else {
                            final file = File(newUrl);
                            if (await file.exists()) {
                              final appDocDir =
                                  await getApplicationDocumentsDirectory();
                              final avatarsDir =
                                  Directory('${appDocDir.path}/avatars');
                              if (!await avatarsDir.exists()) {
                                await avatarsDir.create(recursive: true);
                              }
                              final permanentPath =
                                  '${avatarsDir.path}/${user.id}_avatar.$ext';
                              final permanentFile =
                                  await file.copy(permanentPath);
                              newUrl = permanentFile.path;

                              if (client != null) {
                                await client.storage
                                    .from(bucketName)
                                    .upload(
                                      fileName,
                                      permanentFile,
                                      fileOptions:
                                          const FileOptions(upsert: true),
                                    );
                                final publicUrl = client.storage
                                    .from(bucketName)
                                    .getPublicUrl(fileName);
                                if (publicUrl.isNotEmpty) {
                                  newUrl = publicUrl;
                                  isCloudUploaded = true;
                                }
                              }
                            }
                          }
                        } catch (e) {
                          debugPrint(
                            'Avatar storage notice: $e',
                          );
                        }
                      }

                      if (user != null) {
                        final updated = user.copyWith(
                          avatarUrl: newUrl.isNotEmpty ? newUrl : null,
                        );
                        await ref
                            .read(authStateProvider.notifier)
                            .updateUser(updated);
                      }

                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }

                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isCloudUploaded
                                  ? 'Profile photo uploaded and updated successfully!'
                                  : 'Profile photo saved successfully!',
                            ),
                            backgroundColor: AppColors.semanticGreen,
                          ),
                        );
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authState = ref.watch(authStateProvider);
    final user = authState.value;
    final isGuest = user == null || user.id == 'guest';

    if (isGuest) {
      return Scaffold(
        appBar: const LumadTopNavbar(),
        body: LumadBackground(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: BrandCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_off_rounded,
                        size: 64,
                        color: AppColors.gold500,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Profile Locked',
                        style: AppTypography.h2.copyWith(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sign in or create a free account to view your profile, track stats, and customize your avatar!',
                        style: AppTypography.body.copyWith(
                          color: AppColors.creamBorder,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      BrandButton(
                        text: 'Sign In / Register',
                        type: BrandButtonType.gold,
                        onPressed: () => context.push('/login'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      BrandButton(
                        text: 'Settings & Accessibility',
                        icon: Icons.settings,
                        type: BrandButtonType.secondary,
                        onPressed: () => context.push('/settings'),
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

    final achievementsAsync = ref.watch(achievementsProvider);
    final classroomsAsync = ref.watch(myClassroomsStreamProvider);
    final langCode = ref.watch(localizationProvider);
    final frameGradient = AppColors.getFrameGradient(user.equippedFrame);

    return Scaffold(
      appBar: const LumadTopNavbar(),
      body: LumadBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Flush User Header (Larger Avatar Circle, Equipped Frame, Clean Stats Readout)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Column(
                    children: [
                      Center(
                        child: GestureDetector(
                          onTap: () {
                            _showEditProfileOptionsModal(
                              context,
                              user.name,
                              user.avatarUrl,
                            );
                          },
                          child: Container(
                            padding: (user.equippedFrame != null)
                                ? const EdgeInsets.all(5)
                                : EdgeInsets.zero,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: frameGradient,
                              border: (user.equippedFrame != null &&
                                      frameGradient == null)
                                  ? Border.all(
                                      color: AppColors.gold500,
                                      width: 5.0,
                                    )
                                  : null,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.getFrameShadowColor(
                                    user.equippedFrame,
                                  ).withValues(alpha: 0.6),
                                  offset: const Offset(0, 4),
                                  blurRadius: (user.equippedFrame != null)
                                      ? 10
                                      : 0,
                                ),
                              ],
                            ),
                            child: Container(
                              padding: user.equippedFrame != null
                                  ? const EdgeInsets.all(3)
                                  : EdgeInsets.zero,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.creamSurface,
                              ),
                              child: CircleAvatar(
                                radius: 72,
                                backgroundColor: AppColors.forest500,
                                backgroundImage:
                                    getAvatarImage(user.avatarUrl),
                                child: (user.avatarUrl == null ||
                                        user.avatarUrl!.isEmpty)
                                    ? Text(
                                        user.name.isNotEmpty
                                            ? user.name
                                                  .substring(0, 1)
                                                  .toUpperCase()
                                            : 'L',
                                        style: AppTypography.displayBold
                                            .copyWith(
                                              color: Colors.white,
                                              fontSize: 52,
                                            ),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: Text(
                          user.name +
                              (user.equippedFrame == 'badge_inabal_weave'
                                  ? ' 🧵'
                                  : user.equippedFrame == 'badge_dagmay_pattern'
                                  ? ' 🪡'
                                  : user.equippedFrame == 'badge_kudlong_lute'
                                  ? ' 🪕'
                                  : user.equippedFrame ==
                                        'badge_badtadj_embroidered'
                                  ? ' 🧶'
                                  : ''),
                          style: AppTypography.h2.copyWith(
                            color: AppColors.textColor(context),
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        style: AppTypography.mono.copyWith(
                          color: AppColors.subtitleColor(context),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      // Statistical Readout Row (Streak, Total XP, & Streak Freezes)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => StreakDashboardScreen.show(context),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.local_fire_department,
                                    color: AppColors.terracotta,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${user.streakDays} ${user.streakDays == 1 ? 'Day' : 'Days'}',
                                          style: AppTypography.mono.copyWith(
                                            color: isDark
                                                ? Colors.white
                                                : AppColors.forest900,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          'Streak',
                                          style: AppTypography.caption.copyWith(
                                            color: isDark
                                                ? AppColors.creamBorder
                                                : AppColors.forest700,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Container(
                            height: 24,
                            width: 1,
                            color: isDark
                                ? AppColors.creamBorder.withValues(alpha: 0.4)
                                : AppColors.forest700.withValues(alpha: 0.3),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => XpDashboardScreen.show(context),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.bolt,
                                    color: AppColors.gold500,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${user.totalXp} XP',
                                          style: AppTypography.mono.copyWith(
                                            color: isDark
                                                ? Colors.white
                                                : AppColors.forest900,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          'Total XP',
                                          style: AppTypography.caption.copyWith(
                                            color: isDark
                                                ? AppColors.creamBorder
                                                : AppColors.forest700,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Container(
                            height: 24,
                            width: 1,
                            color: isDark
                                ? AppColors.creamBorder.withValues(alpha: 0.4)
                                : AppColors.forest700.withValues(alpha: 0.3),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => context.push('/shop'),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.diamond,
                                    color: AppColors.gold500,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${user.crystals}',
                                          style: AppTypography.mono.copyWith(
                                            color: isDark
                                                ? Colors.white
                                                : AppColors.forest900,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          'Crystals',
                                          style: AppTypography.caption.copyWith(
                                            color: isDark
                                                ? AppColors.creamBorder
                                                : AppColors.forest700,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Recent Achievements Showcase (Dynamic from achievementsProvider)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      RegionalStrings.get(langCode, 'recentAchievements'),
                      style: AppTypography.h3,
                    ),
                    TextButton(
                      onPressed: () => context.push('/achievements'),
                      child: Text(
                        RegionalStrings.get(langCode, 'viewAll'),
                        style: AppTypography.labelBold.copyWith(
                          color: AppColors.gold500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                achievementsAsync.when(
                  data: (achievements) {
                    final unlockedList = achievements
                        .where((a) => a.isUnlocked)
                        .toList();
                    if (unlockedList.isEmpty) {
                      return BrandCard(
                        onTap: () => context.push('/achievements'),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: AppColors.forest700,
                              child: Icon(
                                Icons.emoji_events,
                                color: AppColors.gold500,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'No Trophies Unlocked Yet',
                                    style: AppTypography.h3.copyWith(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    'Complete lessons & build streaks to earn your first badge!',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.creamBorder,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              color: AppColors.gold500,
                            ),
                          ],
                        ),
                      );
                    }

                    final previewList = unlockedList.take(3).toList();

                    return Row(
                      children: previewList.map((ach) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4.0,
                            ),
                            child: SizedBox(
                              height: 115,
                              child: BrandCard(
                                backgroundColor: AppColors.gold500,
                                onTap: () => context.push('/achievements'),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      ach.resolvedEmoji,
                                      style: const TextStyle(fontSize: 26),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      ach.title,
                                      style: AppTypography.labelBold.copyWith(
                                        fontSize: 11,
                                        color: AppColors.forest900,
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      ach.isUnlocked
                                          ? 'Unlocked'
                                          : '${(ach.progressRatio * 100).toInt()}%',
                                      style: AppTypography.caption.copyWith(
                                        fontSize: 10,
                                        color: AppColors.forest800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(8.0),
                      child: LinearProgressIndicator(color: AppColors.gold500),
                    ),
                  ),
                  error: (err, stack) => const SizedBox.shrink(),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Journey Management Section & Classroom Shortcut Button Card
                Text('Journey Management', style: AppTypography.h3),
                const SizedBox(height: AppSpacing.sm),

                // Dedicated Edit Profile & Avatar Card
                AppCard(
                  onTap: isGuest
                      ? () => showGuestLockDialog(
                          context,
                          title: 'Profile Customization Locked 🔒',
                          message: 'Guests cannot customize profile display names or upload avatar photos.',
                        )
                      : () => _showEditProfileOptionsModal(
                          context,
                          user.name,
                          user.avatarUrl,
                        ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.manage_accounts_rounded,
                        color: AppColors.gold500,
                        size: 32,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Edit Profile & Avatar',
                              style: AppTypography.h3.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Update your display name and profile picture',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.creamBorder,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.gold500),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                classroomsAsync.when(
                  data: (snapshot) {
                    final docs = snapshot.docs;
                    final isEnrolled = docs.isNotEmpty;

                    if (isEnrolled) {
                      final doc = docs.first;
                      final data = doc.data();
                      final className = data['name'] ?? 'Classroom';
                      final school =
                          data['schoolOrCenter'] ?? 'School / Center';
                      final rawSy = (data['schoolYear'] as String?)?.trim();
                      final schoolYear = (rawSy != null && rawSy.isNotEmpty)
                          ? rawSy
                          : null;

                      return BrandCard(
                        onTap: () {
                          context.push(
                            '/classroom/dashboard',
                            extra: ClassroomDashboardArgs(
                              classId: doc.id,
                              classroomData: data,
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            const Icon(
                              Icons.school,
                              size: 32,
                              color: AppColors.gold500,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    className,
                                    style: AppTypography.h3.copyWith(
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    schoolYear != null
                                        ? 'School / Center: $school • $schoolYear'
                                        : 'School / Center: $school',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.creamBorder,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              color: AppColors.gold500,
                            ),
                          ],
                        ),
                      );
                    }

                    // Not Enrolled: Join Classroom Button Card
                    return BrandCard(
                      onTap: isGuest
                          ? () => showGuestLockDialog(
                              context,
                              title: 'Educator Classroom Locked 🔒',
                              message: 'Guests cannot join teacher classrooms or submit assignments to rosters.',
                            )
                          : () => _showJoinClassroomModal(context),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.school,
                            size: 32,
                            color: AppColors.gold500,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  RegionalStrings.get(
                                    langCode,
                                    'joinClassroom',
                                  ),
                                  style: AppTypography.h3.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  'Connect with your educator & classmates',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.creamBorder,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: AppColors.gold500,
                          ),
                        ],
                      ),
                    );
                  },
                  loading: () => const LumadCardSkeleton(),
                  error: (e, _) => Text(
                    'Error loading classroom: $e',
                    style: const TextStyle(color: AppColors.semanticRed),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Crystal Shop Shortcut
                BrandCard(
                  onTap: () => context.push('/shop'),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.diamond,
                        size: 32,
                        color: AppColors.gold500,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              RegionalStrings.get(langCode, 'shopTitle'),
                              style: AppTypography.h3.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Spend crystals on power-ups & avatar frames',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.creamBorder,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.gold500),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Global Leaderboard Shortcut
                AppCard(
                  onTap: () => context.push('/leaderboard'),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.leaderboard,
                        color: AppColors.gold500,
                        size: 32,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              RegionalStrings.get(
                                langCode,
                                'globalLeaderboard',
                              ),
                              style: AppTypography.h3.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'See top Mansaka learners worldwide',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.creamBorder,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.gold500),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Settings Shortcut
                AppCard(
                  onTap: () => context.push('/settings'),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.settings_outlined,
                        color: AppColors.gold500,
                        size: 32,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              RegionalStrings.get(langCode, 'appSettings'),
                              style: AppTypography.h3.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Preferences, audio & notifications',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.creamBorder,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.gold500),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Auth Button
                BrandButton(
                  text: isGuest ? 'Sign In / Register' : 'Sign Out',
                  type: isGuest
                      ? BrandButtonType.primary
                      : BrandButtonType.secondary,
                  onPressed: () async {
                    if (isGuest) {
                      context.push('/login');
                    } else {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text('Sign Out', style: AppTypography.h3),
                          content: Text(
                            'Are you sure you want to sign out?',
                            style: AppTypography.body,
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: const Text(
                                'Sign Out',
                                style: TextStyle(
                                  color: AppColors.semanticRed,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        await ref.read(authStateProvider.notifier).logout();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Successfully signed out. 👋'),
                            ),
                          );
                          context.go('/login');
                        }
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
