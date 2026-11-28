import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/card_config.dart';
import '../../core/economy_config.dart';
import '../../core/fire.dart';
import '../../data/shop_repository.dart';
import '../../data/wallet_repository.dart';
import '../../providers.dart';
import '../../services/app_clock.dart';
import '../../theme/tokens.dart';
import '../../theme/glow_colors.dart';
import '../../theme/widgets/card_art.dart';
import '../../theme/widgets/glow_bottom_sheet.dart';
import '../../theme/widgets/glow_card.dart';
import '../../theme/widgets/glow_primary_button.dart';
import '../../theme/widgets/glow_mascot.dart';
import '../../theme/widgets/glow_motion.dart';
import '../../theme/widgets/stat_tile.dart';
import '../card/card_details_sheet.dart';
import '../card/my_card.dart';
import '../guide/guide_button.dart';
import '../guide/info_button.dart';
import '../shared/settings_button.dart';
import 'blanket_color.dart';

final _ownedItemsStreamProvider = StreamProvider.autoDispose<Set<String>>((
  ref,
) {
  return ref.watch(walletRepositoryProvider).watchOwnedItemIds();
});

/// Every card color, the starting one first. These are the former blanket
/// colors, under the same ids.
List<BlanketConfig> get _allColors => [
  const BlanketConfig(defaultBlanketId, defaultBlanketColor, 0),
  ...EconomyConfig.blankets,
  ...EconomyConfig.fireLevelRewardBlankets.values,
  EconomyConfig.examPeriodRewardBlanket,
];

const _decorSections = [
  ('โลโก้', cardLogos),
  ('กรอบ', cardFrames),
  ('สติกเกอร์ (ติดได้ $maxCardStickers ชิ้น)', cardStickers),
];

/// Where the student card is dressed up: what's owned, and the shop.
class RoomScreen extends ConsumerStatefulWidget {
  const RoomScreen({super.key});

  @override
  ConsumerState<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends ConsumerState<RoomScreen> {
  bool _shop = false;

  @override
  Widget build(BuildContext context) {
    final fire = ref.watch(fireStateStreamProvider).value;
    final wallet = ref.watch(walletStreamProvider).value;
    final profile = ref.watch(cardProfileStreamProvider).value;
    final owned = ref.watch(_ownedItemsStreamProvider).value ?? const {};

    return Scaffold(
      appBar: AppBar(
        title: const Text('บัตร'),
        actions: const [SettingsButton(), GuideButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(32),
            ),
            child: CustomPaint(
              foregroundPainter: StitchedPaperPainter(
                Theme.of(context).colorScheme.outline.withValues(alpha: .3),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _ScrapbookHeader(),
                    MyStudentCard(onTap: () => showCardDetailsSheet(context)),
                    TextButton.icon(
                      onPressed: () => showCardDetailsSheet(context),
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      label: const Text('แก้โปรไฟล์ รูป และอวตาร'),
                    ),
                    const SizedBox(height: GlowSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'ไฟและโล่',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        const InfoButton(GuideTip.fireAndShields),
                      ],
                    ),
                    GlowCard(
                      pastel: GlowPastel.peach,
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Expanded(
                            child: StatTile(
                              value: '${wallet?.coins ?? 0}',
                              label: 'เหรียญ',
                            ),
                          ),
                          Expanded(
                            child: StatTile(
                              value: '${fire?.shields ?? 0}/$maxShields',
                              label: 'โล่',
                            ),
                          ),
                          Expanded(
                            child: StatTile(
                              value: '${fire?.longestStreak ?? 0}',
                              label: 'สตรีคยาวสุด',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: GlowSpacing.xl),
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: false,
                          icon: MediaQuery.textScalerOf(context).scale(15) > 22
                              ? null
                              : const Icon(Icons.favorite_border),
                          label: const Text('ของฉัน'),
                        ),
                        ButtonSegment(
                          value: true,
                          icon: MediaQuery.textScalerOf(context).scale(15) > 22
                              ? null
                              : const Icon(Icons.storefront_outlined),
                          label: const Text('ร้านค้า'),
                        ),
                      ],
                      selected: {_shop},
                      onSelectionChanged: (v) =>
                          setState(() => _shop = v.single),
                    ),
                    if (_shop) ...[
                      const SizedBox(height: GlowSpacing.lg),
                      _ShieldRow(onBuy: _buyShield),
                    ],
                    ..._colorSection(wallet?.equippedBlanketId, owned),
                    for (final (title, items) in _decorSections)
                      ..._decorSection(
                        title,
                        items,
                        owned,
                        inUse: {
                          profile?.logoId ?? defaultLogoId,
                          profile?.frameId ?? defaultFrameId,
                          ...parseStickerIds(profile?.stickerIds ?? ''),
                        },
                        cardColor: blanketColorOf(wallet?.equippedBlanketId),
                      ),
                    const SizedBox(height: GlowSpacing.xl),
                    Text(
                      'บัตรเล็ก ๆ ที่เติบโตไปกับเรา',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _section(String title, List<Widget> tiles) => [
    const SizedBox(height: GlowSpacing.xl),
    Text(title, style: Theme.of(context).textTheme.titleMedium),
    const SizedBox(height: GlowSpacing.sm),
    if (tiles.isEmpty)
      Text('มีครบแล้ว', style: Theme.of(context).textTheme.bodyMedium)
    else
      LayoutBuilder(
        builder: (context, constraints) {
          final swatches = title == 'สีบัตร';
          final columns = MediaQuery.textScalerOf(context).scale(15) > 22
              ? 2
              : 3;
          final width = swatches
              ? 56.0
              : (constraints.maxWidth - (columns - 1) * 8) / columns;
          return Wrap(
            spacing: GlowSpacing.sm,
            runSpacing: GlowSpacing.lg,
            children: [
              for (final tile in tiles) SizedBox(width: width, child: tile),
            ],
          );
        },
      ),
  ];

  List<Widget> _colorSection(String? equippedId, Set<String> owned) {
    bool has(BlanketConfig c) =>
        c.id == defaultBlanketId || owned.contains(c.id);
    // Reward colors have no price and never appear in the shop.
    final colors = _shop
        ? EconomyConfig.blankets.where((c) => !has(c)).toList()
        : _allColors.where(has).toList();
    return _section('สีบัตร', [
      for (final (i, color) in colors.indexed)
        _ItemTile(
          label: 'สีบัตรแบบที่ ${i + 1}',
          fill: Color(color.colorValue),
          inUse: !_shop && color.id == (equippedId ?? defaultBlanketId),
          price: _shop ? color.priceCoins : null,
          onTap: () => _shop
              ? _buy(
                  'สีบัตรนี้',
                  color.priceCoins,
                  (shop, now) => shop.buyBlanket(color, now),
                )
              : ref.read(walletRepositoryProvider).equipBlanket(color.id),
        ),
    ]);
  }

  List<Widget> _decorSection(
    String title,
    List<CardDecor> items,
    Set<String> owned, {
    required Set<String> inUse,
    required Color cardColor,
  }) {
    bool has(CardDecor d) => d.isFree || owned.contains(d.id);
    return _section(title, [
      for (final decor in items.where((d) => _shop ? !has(d) : has(d)))
        _ItemTile(
          label: decor.name,
          inUse: !_shop && inUse.contains(decor.id),
          price: _shop ? decor.priceCoins : null,
          onTap: () => _shop
              ? _buy(
                  decor.name,
                  decor.priceCoins,
                  (shop, now) => shop.buyDecor(decor, now),
                )
              : ref.read(cardRepositoryProvider).use(decor),
          child: switch (decor.kind) {
            CardDecorKind.logo => CardLogo(decor.id, size: 40),
            CardDecorKind.sticker => CardSticker(decor.id, size: 44),
            CardDecorKind.frame => SizedBox(
              width: 56,
              height: 46,
              child: ColoredBox(
                color: cardColor,
                child: CustomPaint(
                  painter: CardFramePainter(decor.id, GlowBaseColors.ink),
                ),
              ),
            ),
          },
        ),
    ]);
  }

  Future<void> _buy(
    String name,
    int price,
    Future<PurchaseResult> Function(ShopRepository, DateTime) purchase,
  ) async {
    final shop = ref.read(shopRepositoryProvider);
    final now = ref.read(clockProvider)();
    if (!await _confirmPurchase(context, name, price)) return;
    final result = await purchase(shop, now);
    if (mounted) _showPurchaseSnackBar(context, result);
  }

  Future<void> _buyShield() => _buy(
    'โล่ 1 อัน',
    EconomyConfig.shieldPriceCoins,
    (shop, now) => shop.buyShield(now),
  );
}

class _ScrapbookHeader extends StatelessWidget {
  const _ScrapbookHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MediaQuery.withNoTextScaling(
      child: ExcludeSemantics(
        child: SizedBox(
          height: 106,
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: Container(
                  width: 62,
                  height: 7,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface,
                    borderRadius: BorderRadius.circular(GlowRadius.pill),
                  ),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Glow',
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontFamily: 'Fredoka',
                          fontSize: 34,
                        ),
                      ),
                      Text('บัตรของฉัน', style: theme.textTheme.labelSmall),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 3,
                top: 24,
                child: Transform.rotate(
                  angle: -.15,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.colorScheme.primaryContainer,
                        width: 4,
                      ),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.colorScheme.outline),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CardLogo(defaultLogoId, size: 20),
                          Text(
                            'Glow',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFamily: 'Fredoka',
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(
                right: 0,
                top: 8,
                child: GlowMascot(pose: GlowMascotPose.sleeping, size: 84),
              ),
              Positioned(
                right: 12,
                top: 68,
                child: Transform.rotate(
                  angle: -.16,
                  child: Container(
                    width: 50,
                    height: 12,
                    color: context.glowColors
                        .pastel(GlowPastel.lilac)
                        .withValues(alpha: .85),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShieldRow extends StatelessWidget {
  final VoidCallback onBuy;

  const _ShieldRow({required this.onBuy});

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      onTap: onBuy,
      child: Wrap(
        spacing: GlowSpacing.md,
        runSpacing: GlowSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Icon(Icons.shield_outlined),
          Text(
            'โล่ กันไฟลด 1 คืน',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          Text(
            '${EconomyConfig.shieldPriceCoins} เหรียญ',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  /// Visible on decoration tiles and read out by screen readers.
  final String label;
  final Color? fill;
  final Widget? child;
  final bool inUse;
  final int? price;
  final VoidCallback onTap;

  const _ItemTile({
    required this.label,
    this.fill,
    this.child,
    required this.inUse,
    required this.price,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final swatch = fill != null;
    final duration = glowMotionDuration(context, 180);
    return Semantics(
      label: [
        label,
        if (price != null) '$price เหรียญ',
        if (inUse) 'ใช้อยู่',
      ].join(' '),
      button: true,
      onTap: onTap,
      selected: inUse,
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            decoration: ShapeDecoration(
              color: swatch
                  ? theme.colorScheme.surface
                  : inUse
                  ? context.glowColors.pastel(GlowPastel.lilac)
                  : theme.scaffoldBackgroundColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  swatch ? 28 : GlowRadius.button,
                ),
                side: BorderSide(
                  color: inUse
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outline.withValues(alpha: .4),
                  width: inUse ? GlowStroke.focus : GlowStroke.outline,
                ),
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(
                swatch ? 28 : GlowRadius.button,
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: swatch ? 56 : 124),
                  child: Stack(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(6, swatch ? 8 : 18, 6, 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (swatch)
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: fill,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: theme.colorScheme.outline.withValues(
                                      alpha: .4,
                                    ),
                                  ),
                                ),
                              )
                            else ...[
                              if (child != null)
                                SizedBox(
                                  height: 46,
                                  child: Center(child: child),
                                ),
                              const SizedBox(height: GlowSpacing.sm),
                              Text(
                                label,
                                style: theme.textTheme.labelSmall,
                                textAlign: TextAlign.center,
                              ),
                            ],
                            if (price != null) ...[
                              const SizedBox(height: GlowSpacing.xs),
                              Text(
                                '$price เหรียญ',
                                style: theme.textTheme.labelSmall,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ],
                        ),
                      ),
                      Positioned(
                        top: GlowSpacing.xs,
                        right: GlowSpacing.xs,
                        child: AnimatedScale(
                          scale: inUse ? 1 : 0,
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          child: CircleAvatar(
                            radius: 10,
                            backgroundColor: theme.colorScheme.onSurface,
                            child: Icon(
                              Icons.check,
                              color: theme.colorScheme.surface,
                              size: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!swatch)
            Positioned(
              top: -5,
              left: 0,
              right: 0,
              child: Center(
                child: Transform.rotate(
                  angle: -.1,
                  child: Container(
                    width: 34,
                    height: 11,
                    color: context.glowColors
                        .pastel(GlowPastel.lilac)
                        .withValues(alpha: .85),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Future<bool> _confirmPurchase(
  BuildContext context,
  String name,
  int price,
) async {
  final confirmed = await showGlowBottomSheet<bool>(
    context: context,
    builder: (context) => SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ซื้อ$name ราคา $price เหรียญ',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: GlowSpacing.lg),
          GlowPrimaryButton(
            label: 'ซื้อ',
            onPressed: () => Navigator.of(context).pop(true),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('ยกเลิก'),
          ),
        ],
      ),
    ),
  );
  return confirmed ?? false;
}

void _showPurchaseSnackBar(BuildContext context, PurchaseResult result) {
  final message = switch (result) {
    PurchaseResult.success => 'ซื้อสำเร็จ',
    PurchaseResult.notEnoughCoins => 'เหรียญไม่พอ',
    PurchaseResult.alreadyOwned => 'มีอยู่แล้ว',
    PurchaseResult.shieldAlreadyFull => 'มีโล่ครบแล้ว',
    PurchaseResult.shieldAlreadyPurchasedThisWeek =>
      'ซื้อโล่ได้สัปดาห์ละ 1 อัน',
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
