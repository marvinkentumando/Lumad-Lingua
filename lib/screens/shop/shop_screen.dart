import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../utils/constants.dart';
import '../../utils/audio_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/localization_provider.dart';
import '../../utils/app_localizations.dart';
import '../../models/shop_item_model.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_filter_chip.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/lumad_detail_navbar.dart';
import '../../widgets/common/guest_lock_dialog.dart';

class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  String _selectedCategory = 'All';
  String? _previewFrameId;
  late ConfettiController _confettiController;

  ImageProvider? _getAvatarImage(String? url) {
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

  String _getFrameName(String? frameId) {
    if (frameId == null) return 'Default Border';
    final match = _items.firstWhere(
      (item) => item.id == frameId,
      orElse: () => ShopItemModel(
        id: frameId,
        name: 'Equipped Frame',
        description: '',
        priceCrystals: 0,
        type: ShopItemType.avatarFrame,
      ),
    );
    return match.name;
  }

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  final List<String> _categories = [
    'All',
    'Streak Protection',
    'Avatar Frames',
    'Badges',
    'Themes',
    'Power-ups',
  ];

  final List<ShopItemModel> _items = const [
    ShopItemModel(
      id: 'streak_freeze',
      name: 'Streak Freeze 🧊',
      description: 'Protects your daily streak if you miss a day of practice due to travel or work.',
      priceCrystals: 150,
      type: ShopItemType.streakFreeze,
      badgeText: 'STREAK PROTECT',
    ),
    ShopItemModel(
      id: 'frame_golden_weave',
      name: 'Golden Ancestral Weave Frame',
      description:
          'Sacred dual-tone golden regalia frame wrapping your profile avatar.',
      priceCrystals: 200,
      type: ShopItemType.avatarFrame,
      badgeText: 'AVATAR FRAME',
    ),
    ShopItemModel(
      id: 'frame_datu_crest',
      name: 'Datu Tribal Crest Border',
      description: 'High-status Datu honor crest border with ancestral geometric patterns.',
      priceCrystals: 250,
      type: ShopItemType.avatarFrame,
      badgeText: 'AVATAR FRAME',
    ),
    ShopItemModel(
      id: 'frame_dagmay_woven',
      name: 'Dagmay Woven Regalia',
      description:
          'Intricate Mandaya & Mansaka woven pattern border for learners.',
      priceCrystals: 180,
      type: ShopItemType.avatarFrame,
      badgeText: 'AVATAR FRAME',
    ),
    ShopItemModel(
      id: 'frame_agong_bronze',
      name: 'Agong Bronze Ceremonial Gong Frame',
      description: 'Resonant bronze ceremonial gong border honoring ancestral Lumad music.',
      priceCrystals: 220,
      type: ShopItemType.avatarFrame,
      badgeText: 'AVATAR FRAME',
    ),
    ShopItemModel(
      id: 'frame_bangkaw_spear',
      name: 'Bangkaw Spear & Shield Frame',
      description: 'Warrior Bangkaw spear and shield regalia border representing bravery.',
      priceCrystals: 240,
      type: ShopItemType.avatarFrame,
      badgeText: 'AVATAR FRAME',
    ),
    ShopItemModel(
      id: 'frame_kagikit_boat',
      name: 'Kagikit Royal Ancestral Boat Frame',
      description: 'Majestic Kagikit royal raft frame celebrating river navigation heritage.',
      priceCrystals: 260,
      type: ShopItemType.avatarFrame,
      badgeText: 'AVATAR FRAME',
    ),
    ShopItemModel(
      id: 'custom_theme_pass',
      name: 'Royal Crimson & Gold Theme Pass',
      description:
          'Unlock alternate seasonal UI palettes across app cards and banners.',
      priceCrystals: 150,
      type: ShopItemType.themePass,
      badgeText: 'THEME PASS',
    ),
    ShopItemModel(
      id: 'xp_booster',
      name: 'XP Double Booster (24h)',
      description: 'Earn 2x XP on all completed lessons for 24 hours.',
      priceCrystals: 100,
      type: ShopItemType.powerUp,
      badgeText: 'POWER-UP',
    ),
    ShopItemModel(
      id: 'badge_inabal_weave',
      name: 'Inabal Weave Pin 🧵',
      description:
          'Exclusive woven pin representing sacred Mansaka textile geometry.',
      priceCrystals: 120,
      type: ShopItemType.avatarFrame,
      badgeText: 'WEAVING BADGE',
    ),
    ShopItemModel(
      id: 'badge_dagmay_pattern',
      name: 'Dagmay Pattern Badge 🪡',
      description:
          'Traditional Mandaya & Mansaka abaca indigo-dyed textile badge.',
      priceCrystals: 140,
      type: ShopItemType.avatarFrame,
      badgeText: 'WEAVING BADGE',
    ),
    ShopItemModel(
      id: 'frame_agong_resonance',
      name: 'Golden Agong Resonance Border 🛎️',
      description: 'Radiant golden frame inspired by sacred Mansaka ceremonial bronze gongs.',
      priceCrystals: 280,
      type: ShopItemType.avatarFrame,
      badgeText: 'PREMIUM FRAME',
    ),
    ShopItemModel(
      id: 'frame_river_wave',
      name: 'Mandaya River Wave Frame 🌊',
      description:
          'Flowing geometric border celebrating ancestral river settlements.',
      priceCrystals: 300,
      type: ShopItemType.avatarFrame,
      badgeText: 'PREMIUM FRAME',
    ),
    ShopItemModel(
      id: 'effect_gold_name_glow',
      name: 'Royal Gold Name Glow ✨',
      description: 'Makes your display name shine with a radiant gold aura across leaderboards.',
      priceCrystals: 400,
      type: ShopItemType.themePass,
      badgeText: 'NAME EFFECT',
    ),
    ShopItemModel(
      id: 'frame_paratina_silver',
      name: 'Paratina Silver Chest Disc Frame',
      description: 'Modeled after the traditional Mansaka Paratina circular silver chest ornament.',
      priceCrystals: 220,
      type: ShopItemType.avatarFrame,
      badgeText: 'MANSAKA REGALIA',
    ),
    ShopItemModel(
      id: 'frame_gimbal_drum',
      name: 'Gimbal Deerskin Drum Frame',
      description: 'Crafted after the traditional Mansaka Gimbal wood and deerskin drum.',
      priceCrystals: 240,
      type: ShopItemType.avatarFrame,
      badgeText: 'MANSAKA REGALIA',
    ),
    ShopItemModel(
      id: 'frame_davao_gold',
      name: 'Davao de Oro Gold Valley Frame',
      description: 'Celebrating the gold-rich river valleys of Nabunturan and Davao de Oro.',
      priceCrystals: 280,
      type: ShopItemType.avatarFrame,
      badgeText: 'PREMIUM FRAME',
    ),
    ShopItemModel(
      id: 'badge_kudlong_lute',
      name: 'Kudlong Boat Lute Pin 🪕',
      description: 'Honors the traditional Mansaka Kudlong two-stringed wooden boat lute.',
      priceCrystals: 130,
      type: ShopItemType.avatarFrame,
      badgeText: 'MANSAKA BADGE',
    ),
    ShopItemModel(
      id: 'badge_badtadj_embroidered',
      name: 'Badtadj Embroidered Top Badge 🧶',
      description: 'Dedicated to the Badtadj traditional Mansaka blouse with needlework.',
      priceCrystals: 160,
      type: ShopItemType.avatarFrame,
      badgeText: 'MANSAKA BADGE',
    ),
    ShopItemModel(
      id: 'heart_refill_elixir',
      name: 'Simballay Gathering Refill 💖',
      description: 'Inspired by the Mansaka Simballay festival—instantly restores stamina hearts.',
      priceCrystals: 80,
      type: ShopItemType.powerUp,
      badgeText: 'STAMINA REFILL',
    ),
    ShopItemModel(
      id: 'quest_3x_booster',
      name: 'Mainit Geothermal Spring 3X Booster 🎯',
      description: 'Inspired by Mainit Hot Springs—earns 3x crystal rewards on daily quests for 3 days.',
      priceCrystals: 200,
      type: ShopItemType.powerUp,
      badgeText: 'POWER-UP',
    ),
    ShopItemModel(
      id: 'theme_paya_crimson',
      name: 'Paya Crimson & Gold Pass',
      description: 'Unlocks a deep crimson and gold UI theme reflecting Paya embroidered garments.',
      priceCrystals: 180,
      type: ShopItemType.themePass,
      badgeText: 'THEME PASS',
    ),
    ShopItemModel(
      id: 'theme_anibina_gold',
      name: 'Anibina Harvest Gold Pass',
      description: 'Unlocks a luminescent gold UI theme celebrating the Anibina Bulawanon harvest.',
      priceCrystals: 180,
      type: ShopItemType.themePass,
      badgeText: 'THEME PASS',
    ),
  ];

  IconData _getIconForItem(ShopItemModel item) {
    if (item.id == 'heart_refill_elixir') return Icons.favorite;
    if (item.id == 'quest_3x_booster') return Icons.stars;
    if (item.badgeText == 'MANSAKA BADGE' ||
        item.badgeText == 'WEAVING BADGE') {
      return Icons.military_tech;
    }
    switch (item.type) {
      case ShopItemType.streakFreeze:
        return Icons.ac_unit;
      case ShopItemType.avatarFrame:
        return Icons.filter_vintage;
      case ShopItemType.themePass:
        return Icons.palette;
      case ShopItemType.powerUp:
        return Icons.bolt;
    }
  }

  void _confirmPurchase(ShopItemModel item, int currentCrystals) {
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      showGuestLockDialog(
        context,
        title: 'Shop Purchases Locked 🔒',
        message: 'Guests cannot purchase items or save inventory items across sessions.',
      );
      return;
    }

    if (currentCrystals < item.priceCrystals) {
      AudioHelper.playSfx(
        AudioHelper.sfxError,
        enabled: ref.read(soundEffectsProvider),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Not enough crystals! Complete more lessons to earn crystals.',
          ),
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cardColor(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Row(
          children: [
            const Icon(Icons.diamond, color: AppColors.gold500, size: 28),
            const SizedBox(width: 8),
            Text(
              'Confirm Purchase',
              style: AppTypography.h3.copyWith(
                color: AppColors.textColor(context),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Purchase "${item.name}" for ${item.priceCrystals} crystals?',
              style: AppTypography.body.copyWith(
                color: AppColors.textColor(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Remaining balance: ${currentCrystals - item.priceCrystals} Crystals',
              style: AppTypography.caption.copyWith(
                color: AppColors.subtitleColor(context),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Cancel',
              style: AppTypography.body.copyWith(
                color: AppColors.subtitleColor(context),
              ),
            ),
          ),
          BrandButton(
            text: 'Confirm Purchase',
            type: BrandButtonType.gold,
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              final authNotifier = ref.read(authStateProvider.notifier);
              final success = await authNotifier.buyShopItem(item);

              if (mounted) {
                if (success) {
                  if (item.type == ShopItemType.themePass) {
                    ref
                        .read(customThemeAccentProvider.notifier)
                        .setAccent(true);
                  }
                  _confettiController.play();
                  HapticFeedback.heavyImpact();
                  _showPurchaseSuccessDialog(item);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Purchase failed. Check crystal balance.'),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  void _showPurchaseSuccessDialog(ShopItemModel item) {
    AudioHelper.playSfx(
      AudioHelper.sfxSuccess,
      enabled: ref.read(soundEffectsProvider),
    );
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.forest800,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Row(
          children: [
            const Icon(Icons.celebration, color: AppColors.gold500, size: 28),
            const SizedBox(width: 8),
            Text(
              'Purchase Successful! 🎉',
              style: AppTypography.h3.copyWith(color: Colors.white),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.gold500.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.gold500, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.gold500.withValues(alpha: 0.5),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    _getIconForItem(item),
                    color: AppColors.gold500,
                    size: 40,
                  ),
                )
                .animate()
                .scale(duration: 550.ms, curve: Curves.elasticOut)
                .then()
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scale(
                  begin: const Offset(1.0, 1.0),
                  end: const Offset(1.08, 1.08),
                  duration: 800.ms,
                )
                .shimmer(duration: 1200.ms, color: AppColors.gold300),
            const SizedBox(height: AppSpacing.md),
            Text(
              'You have successfully acquired "${item.name}"!',
              style: AppTypography.bodyLarge.copyWith(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'It has been added to your inventory and automatically equipped!',
              style: AppTypography.caption.copyWith(color: AppColors.gold400),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          BrandButton(
            text: 'View Profile',
            type: BrandButtonType.secondary,
            onPressed: () {
              Navigator.of(context).pop();
              context.go('/profile');
            },
          ),
          BrandButton(
            text: 'Awesome!',
            type: BrandButtonType.primary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  void _showItemDetailsModal(
    ShopItemModel item,
    bool isOwned,
    bool isEquipped,
    bool canAfford,
    int crystals,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.forest800,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.gold500.withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.gold500, width: 1.5),
              ),
              child: Icon(
                _getIconForItem(item),
                color: AppColors.gold500,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.name,
                style: AppTypography.h3.copyWith(
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.gold100,
                borderRadius: BorderRadius.circular(AppRadius.chip),
              ),
              child: Text(
                item.badgeText ?? 'ITEM',
                style: AppTypography.labelBold.copyWith(
                  color: AppColors.gold800,
                  fontSize: 10,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              item.description,
              style: AppTypography.body.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.diamond, color: AppColors.gold500, size: 20),
                const SizedBox(width: 6),
                Text(
                  '${item.priceCrystals} Crystals',
                  style: AppTypography.h3.copyWith(color: AppColors.gold400),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Close',
              style: TextStyle(color: AppColors.creamBorder),
            ),
          ),
          if (!isOwned)
            BrandButton(
              text: 'Buy Now',
              type: canAfford
                  ? BrandButtonType.gold
                  : BrandButtonType.secondary,
              onPressed: () {
                Navigator.of(context).pop();
                _confirmPurchase(item, crystals);
              },
            )
          else if (!isEquipped)
            BrandButton(
              text: 'Equip Item',
              type: BrandButtonType.gold,
              onPressed: () async {
                Navigator.of(context).pop();
                final authNotifier = ref.read(authStateProvider.notifier);
                if (item.type == ShopItemType.avatarFrame ||
                    item.id.startsWith('badge_')) {
                  await authNotifier.equipFrame(item.id);
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Equipped "${item.name}"!')),
                  );
                }
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final langCode = ref.watch(localizationProvider);
    final user = authState.value;
    final crystals = user?.crystals ?? 0;
    final inventory = user?.inventory ?? [];
    final equippedFrame = user?.equippedFrame;

    final filteredItems = _items.where((item) {
      if (_selectedCategory == 'All') return true;
      if (_selectedCategory.contains('Streak') &&
          item.type == ShopItemType.streakFreeze) {
        return true;
      }
      if (_selectedCategory.contains('Badges') &&
          (item.badgeText == 'WEAVING BADGE' ||
              item.badgeText == 'MANSAKA BADGE')) {
        return true;
      }
      if (_selectedCategory.contains('Frames') &&
          item.type == ShopItemType.avatarFrame &&
          item.badgeText != 'WEAVING BADGE' &&
          item.badgeText != 'MANSAKA BADGE') {
        return true;
      }
      if (_selectedCategory.contains('Themes') &&
          item.type == ShopItemType.themePass) {
        return true;
      }
      if (_selectedCategory.contains('Power-ups') &&
          (item.type == ShopItemType.powerUp ||
              item.type == ShopItemType.streakFreeze)) {
        return true;
      }
      return false;
    }).toList();

    final isTodayClaimed =
        user?.lastDailyCrystalClaimDate != null &&
        DateTime(
          user!.lastDailyCrystalClaimDate!.year,
          user.lastDailyCrystalClaimDate!.month,
          user.lastDailyCrystalClaimDate!.day,
        ).isAtSameMomentAs(
          DateTime(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day,
          ),
        );

    final hasThemePass =
        user != null && user.inventory.contains('custom_theme_pass');
    final isCustomActive = hasThemePass && ref.watch(customThemeAccentProvider);

    final cardGradient = LinearGradient(
      colors: isCustomActive
          ? [
              const Color(0xFF7A1429),
              const Color(0xFFA91D3A),
              const Color(0xFF380912),
            ]
          : [
              const Color(0xFF2E5A36),
              AppColors.forest500,
              const Color(0xFF142917),
            ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
    final cardBorder = Border.all(
      color: isCustomActive ? const Color(0xFF5C0E1E) : AppColors.forest700,
      width: 1.0,
    );
    final cardShadow = BoxShadow(
      color: isCustomActive ? const Color(0xFF1E0308) : const Color(0xFF0A140B),
      offset: const Offset(0, 5),
      blurRadius: 0,
    );

    return Scaffold(
      appBar: LumadDetailNavbar(
        title: RegionalStrings.get(langCode, 'shopTitle'),
      ),
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          LumadBackground(
            child: SafeArea(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: AppSpacing.xs),

                          // Crystal Balance Banner
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFFFFD54F),
                                  AppColors.gold500,
                                  Color(0xFFFFA000),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppRadius.card,
                              ),
                              border: Border.all(
                                color: AppColors.gold700,
                                width: 2.0,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFFC78C00),
                                  offset: Offset(0, 4),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.diamond,
                                  color: AppColors.forest900,
                                  size: 28,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '$crystals Crystals Available',
                                  style: AppTypography.h3.copyWith(
                                    color: AppColors.forest900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Daily Crystal Chest Banner
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              gradient: cardGradient,
                              borderRadius: BorderRadius.circular(
                                AppRadius.card,
                              ),
                              border: cardBorder,
                              boxShadow: [cardShadow],
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.card_giftcard,
                                  color: AppColors.gold500,
                                  size: 28,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Daily Crystal Chest 🎁',
                                        style: AppTypography.labelBold.copyWith(
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Claim +25 Free Crystals Today!',
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.gold400,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  height: 38,
                                  child: BrandButton(
                                    text: isTodayClaimed
                                        ? 'Claimed'
                                        : 'Claim 25💎',
                                    type: BrandButtonType.gold,
                                    onPressed: isTodayClaimed
                                        ? null
                                        : () async {
                                            final claimed = await ref
                                                .read(
                                                  authStateProvider.notifier,
                                                )
                                                .claimDailyCrystals();
                                            if (claimed) {
                                              _confettiController.play();
                                              HapticFeedback.heavyImpact();
                                              AudioHelper.playSfx(
                                                AudioHelper.sfxSuccess,
                                                enabled: ref.read(soundEffectsProvider),
                                              );
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'Claimed +25 Free Crystals! 🎉',
                                                        ),
                                                      ),
                                                    );
                                              }
                                            } else {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'Already claimed today! Come back tomorrow.',
                                                        ),
                                                      ),
                                                    );
                                              }
                                            }
                                          },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Live Avatar Frame Preview Header Card
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.cardColor(context),
                              borderRadius: BorderRadius.circular(AppRadius.card),
                              border: Border.all(color: AppColors.gold500, width: 1.5),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 60,
                                  height: 60,
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: AppColors.getFrameGradient(
                                      _previewFrameId ?? equippedFrame,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.getFrameShadowColor(
                                          _previewFrameId ?? equippedFrame,
                                        ),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  child: CircleAvatar(
                                    backgroundImage: _getAvatarImage(user?.avatarUrl),
                                    child: (user?.avatarUrl?.isEmpty ?? true)
                                        ? Text(
                                            user?.name.isNotEmpty == true ? user!.name[0] : 'U',
                                            style: AppTypography.h3.copyWith(
                                              color: AppColors.forest900,
                                            ),
                                          )
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _previewFrameId != null
                                            ? 'Previewing Frame'
                                            : 'Equipped Avatar Frame',
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.gold400,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _getFrameName(_previewFrameId ?? equippedFrame),
                                        style: AppTypography.labelBold.copyWith(
                                          color: AppColors.textColor(context),
                                          fontSize: 13,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                if (_previewFrameId != null)
                                  TextButton(
                                    onPressed: () => setState(() => _previewFrameId = null),
                                    child: Text(
                                      'Reset',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.semanticRed,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Category Filter Pills
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: _categories.map((cat) {
                                final isSelected = _selectedCategory == cat;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8.0),
                                  child: BrandFilterChip(
                                    label: cat,
                                    isSelected: isSelected,
                                    onSelected: (_) {
                                      setState(() => _selectedCategory = cat);
                                    },
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.68,
                            crossAxisSpacing: AppSpacing.md,
                            mainAxisSpacing: AppSpacing.md,
                          ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final item = filteredItems[index];
                        final isConsumable =
                            item.type == ShopItemType.streakFreeze ||
                            item.type == ShopItemType.powerUp;
                        final isOwned =
                            !isConsumable && inventory.contains(item.id);
                        final isEquipped =
                            !isConsumable &&
                            (item.type == ShopItemType.avatarFrame &&
                                equippedFrame == item.id);
                        final canAfford = crystals >= item.priceCrystals;

                        return BrandCard(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          onTap: () {
                            if (item.type == ShopItemType.avatarFrame) {
                              setState(() => _previewFrameId = item.id);
                            }
                            _showItemDetailsModal(
                              item,
                              isOwned,
                              isEquipped,
                              canAfford,
                              crystals,
                            );
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.gold100,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.chip,
                                      ),
                                    ),
                                    child: Text(
                                      item.badgeText ?? 'ITEM',
                                      style: AppTypography.labelBold.copyWith(
                                        color: AppColors.gold800,
                                        fontSize: 8,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      if (isEquipped)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.semanticGreen,
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.chip,
                                            ),
                                          ),
                                          child: Text(
                                            'EQUIPPED',
                                            style: AppTypography.labelBold
                                                .copyWith(
                                                  color: Colors.white,
                                                  fontSize: 8,
                                                ),
                                          ),
                                        )
                                      else if (isOwned)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.forest700,
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.chip,
                                            ),
                                          ),
                                          child: Text(
                                            'OWNED',
                                            style: AppTypography.labelBold
                                                .copyWith(
                                                  color: AppColors.gold400,
                                                  fontSize: 8,
                                                ),
                                          ),
                                        )
                                      else ...[
                                        const Icon(
                                          Icons.diamond,
                                          color: AppColors.gold500,
                                          size: 12,
                                        ),
                                        const SizedBox(width: 2),
                                        Text(
                                          '${item.priceCrystals}',
                                          style: AppTypography.labelBold
                                              .copyWith(
                                                color: AppColors.gold400,
                                                fontSize: 11,
                                              ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Center(
                                child:
                                    Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: AppColors.gold500.withValues(
                                              alpha: 0.22,
                                            ),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.gold500
                                                  .withValues(alpha: 0.4),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Icon(
                                            _getIconForItem(item),
                                            color: AppColors.gold500,
                                            size: 28,
                                          ),
                                        )
                                        .animate(
                                          onPlay: (c) =>
                                              c.repeat(reverse: true),
                                        )
                                        .scale(
                                          begin: const Offset(1.0, 1.0),
                                          end: const Offset(1.08, 1.08),
                                          duration: 1200.ms,
                                        )
                                        .shimmer(
                                          duration: 2000.ms,
                                          color: AppColors.gold300.withValues(
                                            alpha: 0.5,
                                          ),
                                        ),
                              ),
                              const SizedBox(height: 8),
                              Expanded(
                                child: Center(
                                  child: Text(
                                    item.name,
                                    style: AppTypography.lessonTitle.copyWith(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                width: double.infinity,
                                height: 34,
                                child: Builder(
                                  builder: (context) {
                                    if (isEquipped) {
                                      return BrandButton(
                                        text: 'Equipped',
                                        type: BrandButtonType.secondary,
                                        onPressed: null,
                                      );
                                    } else if (isOwned) {
                                      final bool isEquippable =
                                          item.type ==
                                              ShopItemType.avatarFrame ||
                                          item.id.startsWith('badge_');
                                      if (!isEquippable) {
                                        return BrandButton(
                                          text: 'Owned',
                                          type: BrandButtonType.secondary,
                                          onPressed: null,
                                        );
                                      }
                                      return BrandButton(
                                        text: 'Equip',
                                        type: BrandButtonType.gold,
                                        onPressed: () async {
                                          final user = ref
                                              .read(authStateProvider)
                                              .value;
                                          if (user == null) {
                                            showGuestLockDialog(
                                              context,
                                              title: 'Equipping Cosmetics Locked 🔒',
                                              message: 'Guests cannot equip avatar frames across sessions.',
                                            );
                                            return;
                                          }

                                          final authNotifier = ref.read(
                                            authStateProvider.notifier,
                                          );
                                          final messenger =
                                              ScaffoldMessenger.of(context);
                                          final itemName = item.name;

                                          await authNotifier.equipFrame(
                                            item.id,
                                          );
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Equipped "$itemName"!',
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    } else {
                                      return BrandButton(
                                        text: isConsumable ? 'Buy More' : 'Buy',
                                        type: canAfford
                                            ? BrandButtonType.gold
                                            : BrandButtonType.secondary,
                                        onPressed: () =>
                                            _confirmPurchase(item, crystals),
                                      );
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      }, childCount: filteredItems.length),
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.xxl),
                  ),
                ],
              ),
            ),
          ),
          ConfettiWidget(
            confettiController: _confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            shouldLoop: false,
            colors: const [
              AppColors.gold500,
              AppColors.forest500,
              Colors.white,
              AppColors.semanticGreen,
            ],
          ),
        ],
      ),
    );
  }
}
