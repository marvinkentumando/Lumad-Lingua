import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../utils/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/localization_provider.dart';
import '../../utils/app_localizations.dart';
import '../../models/shop_item_model.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_filter_chip.dart';
import '../../widgets/common/lumad_top_navbar.dart';
import '../../widgets/common/screen_header.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/guest_lock_dialog.dart';

class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  String _selectedCategory = 'All';
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  final List<String> _categories = [
    'All',
    'Streak Protection 🧊',
    'Avatar Frames 🖼️',
    'Profile Banners 🎨',
    'Themes 🎨',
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
      description: 'Sacred dual-tone golden regalia frame wrapping your profile avatar.',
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
      description: 'Intricate Mandaya & Mansaka woven pattern border for learners.',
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
      id: 'banner_ancestral_gold',
      name: 'Ancestral Gold Harvest Banner',
      description: 'Radiant gold harvest pattern header banner on your profile.',
      priceCrystals: 220,
      type: ShopItemType.profileBanner,
      badgeText: 'PROFILE BANNER',
    ),
    ShopItemModel(
      id: 'banner_crimson_festival',
      name: 'Crimson Festival Sun Banner',
      description: 'Royal crimson & gold festival banner with tribal sun motif.',
      priceCrystals: 220,
      type: ShopItemType.profileBanner,
      badgeText: 'PROFILE BANNER',
    ),
    ShopItemModel(
      id: 'banner_forest_weave',
      name: 'Mindanao Forest Weave Banner',
      description: 'Deep forest green geometric tapestry banner for nature lovers.',
      priceCrystals: 200,
      type: ShopItemType.profileBanner,
      badgeText: 'PROFILE BANNER',
    ),
    ShopItemModel(
      id: 'custom_theme_pass',
      name: 'Royal Crimson & Gold Theme Pass',
      description: 'Unlock alternate seasonal UI palettes across app cards and banners.',
      priceCrystals: 150,
      type: ShopItemType.themePass,
      badgeText: 'THEME PASS',
    ),
    ShopItemModel(
      id: 'xp_booster',
      name: 'XP Double Booster (24h)',
      description: 'Earn 2x XP on all completed lessons for 24 hours.',
      priceCrystals: 100,
      type: ShopItemType.themePass,
      badgeText: 'POWER-UP',
    ),
  ];

  IconData _getIconForItem(ShopItemModel item) {
    switch (item.type) {
      case ShopItemType.streakFreeze:
        return Icons.ac_unit;
      case ShopItemType.avatarFrame:
        return Icons.filter_vintage;
      case ShopItemType.profileBanner:
        return Icons.wallpaper;
      case ShopItemType.themePass:
        return Icons.palette;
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not enough crystals! Complete more lessons to earn crystals.')),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cardColor(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.modal)),
        title: Row(
          children: [
            const Icon(Icons.diamond, color: AppColors.gold500, size: 28),
            const SizedBox(width: 8),
            Text('Confirm Purchase', style: AppTypography.h3.copyWith(color: AppColors.textColor(context))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Purchase "${item.name}" for ${item.priceCrystals} crystals?', style: AppTypography.body.copyWith(color: AppColors.textColor(context))),
            const SizedBox(height: 8),
            Text('Remaining balance: ${currentCrystals - item.priceCrystals} Crystals', style: AppTypography.caption.copyWith(color: AppColors.subtitleColor(context))),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('Cancel', style: AppTypography.body.copyWith(color: AppColors.subtitleColor(context))),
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
                  _confettiController.play();
                  HapticFeedback.heavyImpact();
                  _showPurchaseAnimation(item);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Successfully acquired "${item.name}"! 🎉')),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Purchase failed. Check crystal balance.')),
                  );
                }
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
    final crystals = user?.crystals ?? 150;
    final inventory = user?.inventory ?? [];
    final equippedFrame = user?.equippedFrame;
    final equippedBanner = user?.equippedBanner;

    final filteredItems = _items.where((item) {
      if (_selectedCategory == 'All') return true;
      if (_selectedCategory.contains('Streak') && item.type == ShopItemType.streakFreeze) return true;
      if (_selectedCategory.contains('Frames') && item.type == ShopItemType.avatarFrame) return true;
      if (_selectedCategory.contains('Banners') && item.type == ShopItemType.profileBanner) return true;
      if (_selectedCategory.contains('Themes') && item.type == ShopItemType.themePass) return true;
      if (_selectedCategory.contains('Power-ups') && item.type == ShopItemType.themePass) return true;
      return false;
    }).toList();

    return Scaffold(
      appBar: const LumadTopNavbar(),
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
                      ScreenHeader(
                        title: RegionalStrings.get(langCode, 'shopTitle'),
                        subtitle: 'Spend crystals on streak freezes, frames, banners & themes',
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      // Crystal Balance Banner
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFD54F), AppColors.gold500, Color(0xFFFFA000)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          border: Border.all(color: AppColors.gold700, width: 2.0),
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
                            const Icon(Icons.diamond, color: AppColors.forest900, size: 28),
                            const SizedBox(width: 8),
                            Text('$crystals Crystals Available', style: AppTypography.h3.copyWith(color: AppColors.forest900)),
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
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: AppSpacing.md,
                    mainAxisSpacing: AppSpacing.md,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = filteredItems[index];
                      final isConsumable = item.type == ShopItemType.streakFreeze || item.id == 'xp_booster';
                      final isOwned = !isConsumable && inventory.contains(item.id);
                      final isEquipped = !isConsumable && (
                          (item.type == ShopItemType.avatarFrame && equippedFrame == item.id) ||
                          (item.type == ShopItemType.profileBanner && equippedBanner == item.id)
                      );
                      final canAfford = crystals >= item.priceCrystals;

                      return BrandCard(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.gold100,
                                    borderRadius: BorderRadius.circular(AppRadius.chip),
                                  ),
                                  child: Text(
                                    item.badgeText ?? 'ITEM',
                                    style: AppTypography.labelBold.copyWith(color: AppColors.gold800, fontSize: 8),
                                  ),
                                ),
                                if (isEquipped)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.semanticGreen,
                                      borderRadius: BorderRadius.circular(AppRadius.chip),
                                    ),
                                    child: Text('EQUIPPED', style: AppTypography.labelBold.copyWith(color: Colors.white, fontSize: 8)),
                                  )
                                else if (isOwned)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.forest700,
                                      borderRadius: BorderRadius.circular(AppRadius.chip),
                                    ),
                                    child: Text('OWNED', style: AppTypography.labelBold.copyWith(color: AppColors.gold400, fontSize: 8)),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.gold500.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(_getIconForItem(item), color: AppColors.gold500, size: 32),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Expanded(
                              child: Center(
                                child: Text(
                                  item.name,
                                  style: AppTypography.lessonTitle.copyWith(color: Colors.white, fontSize: 13),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.diamond, color: AppColors.gold500, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  '${item.priceCrystals}',
                                  style: AppTypography.xpValue.copyWith(color: AppColors.gold400),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              height: 36,
                              child: Builder(
                                builder: (context) {
                                  if (isEquipped) {
                                    return BrandButton(
                                      text: 'Equipped',
                                      type: BrandButtonType.secondary,
                                      onPressed: null,
                                    );
                                  } else if (isOwned) {
                                    return BrandButton(
                                      text: 'Equip',
                                      type: BrandButtonType.gold,
                                      onPressed: () async {
                                        final user = ref.read(authStateProvider).value;
                                        if (user == null) {
                                          showGuestLockDialog(
                                            context,
                                            title: 'Equipping Cosmetics Locked 🔒',
                                            message: 'Guests cannot equip avatar frames or banners across sessions.',
                                          );
                                          return;
                                        }

                                        final authNotifier = ref.read(authStateProvider.notifier);
                                        final messenger = ScaffoldMessenger.of(context);
                                        final itemName = item.name;

                                        if (item.type == ShopItemType.avatarFrame) {
                                          await authNotifier.equipFrame(item.id);
                                        } else if (item.type == ShopItemType.profileBanner) {
                                          await authNotifier.equipBanner(item.id);
                                        }

                                        messenger.showSnackBar(
                                          SnackBar(content: Text('Equipped "$itemName"! ✨')),
                                        );
                                      },
                                    );
                                  } else {
                                    return BrandButton(
                                      text: isConsumable ? 'Buy More' : 'Buy',
                                      type: canAfford ? BrandButtonType.gold : BrandButtonType.secondary,
                                      onPressed: () => _confirmPurchase(item, crystals),
                                    );
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    childCount: filteredItems.length,
                  ),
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
            colors: const [AppColors.gold500, AppColors.forest500, Colors.white, AppColors.semanticGreen],
          ),
        ],
      ),
    );
  }

  void _showPurchaseAnimation(ShopItemModel item) {
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => _PurchaseAnimationOverlay(
        itemName: item.name,
        itemPrice: item.priceCrystals,
        onComplete: () {
          overlayEntry.remove();
        },
      ),
    );

    Overlay.of(context).insert(overlayEntry);
  }
}

class _PurchaseAnimationOverlay extends StatefulWidget {
  final String itemName;
  final int itemPrice;
  final VoidCallback onComplete;

  const _PurchaseAnimationOverlay({
    required this.itemName,
    required this.itemPrice,
    required this.onComplete,
  });

  @override
  State<_PurchaseAnimationOverlay> createState() => _PurchaseAnimationOverlayState();
}

class _PurchaseAnimationOverlayState extends State<_PurchaseAnimationOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..forward().then((_) {
        widget.onComplete();
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.4),
      child: Stack(
        children: [
          // Center success pop-up banner
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.forest700, AppColors.forest900],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadius.modal),
                border: Border.all(color: AppColors.gold500, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xFFC78C00),
                    offset: Offset(0, 6),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified, color: AppColors.gold500, size: 56)
                      .animate(controller: _controller)
                      .scale(begin: const Offset(0.2, 0.2), end: const Offset(1, 1), curve: Curves.elasticOut, duration: 600.ms)
                      .shimmer(duration: 1000.ms),
                  const SizedBox(height: 16),
                  Text(
                    'Purchase Successful!',
                    style: AppTypography.h2.copyWith(color: AppColors.gold400),
                    textAlign: TextAlign.center,
                  ).animate(controller: _controller).fadeIn(delay: 200.ms, duration: 300.ms),
                  const SizedBox(height: 8),
                  Text(
                    widget.itemName,
                    style: AppTypography.bodyLarge.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ).animate(controller: _controller).fadeIn(delay: 300.ms, duration: 300.ms),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.diamond, color: AppColors.gold500, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        '-${widget.itemPrice} Crystals',
                        style: AppTypography.body.copyWith(color: AppColors.gold300, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ).animate(controller: _controller).fadeIn(delay: 400.ms, duration: 300.ms),
                ],
              ),
            ),
          ),

          // Rolling coin counter from top-right
          Positioned(
            top: 60,
            right: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.gold500,
                borderRadius: BorderRadius.circular(AppRadius.chip),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.diamond, color: AppColors.forest900, size: 20),
                  const SizedBox(width: 6),
                  Text(
                    '-${widget.itemPrice}',
                    style: AppTypography.labelBold.copyWith(color: AppColors.forest900, fontSize: 14),
                  ),
                ],
              ),
            )
                .animate(controller: _controller)
                .slideY(begin: -3.0, end: 0, curve: Curves.elasticOut, duration: 800.ms)
                .rotate(begin: 0.2, end: 0, duration: 800.ms),
          ),

          // Gold coin particle effect flowing towards center
          ...List.generate(6, (index) {
            final randomXOffset = (index - 3) * 40.0;
            final randomYOffset = (index % 2 == 0 ? -1.0 : 1.0) * 30.0;
            return Positioned(
              top: 80 + index * 10.0,
              right: 60 + index * 15.0,
              child: const Icon(Icons.diamond, color: AppColors.gold400, size: 24)
                  .animate(controller: _controller)
                  .fadeIn(duration: 200.ms)
                  .move(
                    begin: Offset.zero,
                    end: Offset(-150.0 + randomXOffset, 250.0 + randomYOffset),
                    duration: 1200.ms,
                    curve: Curves.easeOutCubic,
                  )
                  .scale(
                    begin: const Offset(1.2, 1.2),
                    end: const Offset(0.5, 0.5),
                    duration: 1200.ms,
                  )
                  .fadeOut(delay: 800.ms, duration: 400.ms),
            );
          }),
        ],
      ),
    );
  }
}

