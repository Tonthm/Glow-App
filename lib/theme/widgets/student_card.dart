import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/card_config.dart';
import '../../core/fire.dart';
import '../tokens.dart';
import 'card_art.dart';
import 'glow_mascot.dart';
import 'glow_motion.dart';

/// The size the card is laid out at; it scales to the space it gets.
const Size studentCardSize = Size(344, 266);

/// Black or white, whichever reads better on [background].
Color cardTextColor(Color background) {
  final luminance = background.computeLuminance();
  final onWhiteText = 1.05 / (luminance + 0.05);
  final onBlackText = (luminance + 0.05) / 0.05;
  return onBlackText >= onWhiteText
      ? GlowCardArtColors.black
      : GlowCardArtColors.white;
}

/// Glow's student card, the face of the home screen: who it belongs to, the
/// decorations bought with coins, the fire as stamps, and an avatar that
/// looks rested or sleepy after the latest night.
///
/// Purely visual: everything it shows is passed in.
class StudentCard extends StatelessWidget {
  final Color color;
  final String name;
  final String school;
  final String classYear;
  final String avatarId;
  final String logoId;
  final String frameId;
  final List<String> stickerIds;
  final AvatarMood mood;
  final int fireLevel;
  final int firePoints;

  /// The user's picture, shown instead of the avatar.
  final Uint8List? photo;

  /// Shows an empty line for each detail not filled in yet, on the user's own
  /// card. A shared picture leaves them out.
  final bool showBlanks;
  final VoidCallback? onTap;

  const StudentCard({
    super.key,
    required this.color,
    this.name = '',
    this.school = '',
    this.classYear = '',
    this.avatarId = defaultAvatarId,
    this.logoId = defaultLogoId,
    this.frameId = defaultFrameId,
    this.stickerIds = const [],
    this.mood = AvatarMood.calm,
    required this.fireLevel,
    required this.firePoints,
    this.photo,
    this.showBlanks = false,
    this.onTap,
  });

  static const _stickerSpots = [
    (right: 0.0, top: 54.0, turn: 0.18),
    (right: 284.0, top: 224.0, turn: -0.14),
    (right: 246.0, top: 230.0, turn: 0.06),
  ];

  @override
  Widget build(BuildContext context) {
    final ink = cardTextColor(color);
    final theme = Theme.of(context);
    final level = fireLevel.clamp(0, maxFireLevel);
    final moodWords = switch (photo == null ? mood : AvatarMood.calm) {
      AvatarMood.calm => '',
      AvatarMood.rested => ' อวตารดูสดชื่น',
      AvatarMood.sleepy => ' อวตารดูง่วงนิดหน่อย',
    };
    TextStyle text(double size, {bool bold = false}) => TextStyle(
      fontFamily: 'IBMPlexSansThai',
      fontFamilyFallback: const ['Nunito'],
      fontSize: size,
      height: 1.4,
      fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
      color: ink,
    );
    Widget line(String value, TextStyle style) =>
        Text(value, style: style, maxLines: 1, overflow: TextOverflow.ellipsis);

    final shownName = name.isNotEmpty
        ? name
        : showBlanks
        ? 'ชื่อ ........'
        : 'บัตรของฉัน';
    final face = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 8,
          top: 0,
          bottom: 16,
          child: Material(
            color: color,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(GlowRadius.card),
              side: BorderSide(color: ink, width: GlowStroke.outline),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: CustomPaint(
                foregroundPainter: CardFramePainter(frameId, ink),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          GlowSwap(
                            child: CardLogo(logoId, key: ValueKey(logoId)),
                          ),
                          const SizedBox(width: GlowSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'บัตรนักเรียน',
                                  style: text(15, bold: true),
                                ),
                                Text(
                                  'GLOW CLUB',
                                  style: text(10).copyWith(
                                    fontFamily: 'Fredoka',
                                    letterSpacing: 2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.auto_awesome_outlined,
                            color: ink,
                            size: 22,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Transform.rotate(
                            angle: -0.04,
                            child: Container(
                              width: 82,
                              height: 94,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(
                                  GlowRadius.button,
                                ),
                              ),
                              foregroundDecoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  GlowRadius.button,
                                ),
                                border: Border.all(color: ink),
                              ),
                              child: photo != null
                                  ? Image.memory(
                                      photo!,
                                      fit: BoxFit.cover,
                                      gaplessPlayback: true,
                                    )
                                  : avatarId == defaultAvatarId
                                  ? GlowMascot(
                                      pose: switch (mood) {
                                        AvatarMood.calm => GlowMascotPose.ready,
                                        AvatarMood.rested =>
                                          GlowMascotPose.awake,
                                        AvatarMood.sleepy =>
                                          GlowMascotPose.sleeping,
                                      },
                                      size: 82,
                                    )
                                  : Center(
                                      child: CardAvatar(avatarId, mood: mood),
                                    ),
                            ),
                          ),
                          const SizedBox(width: GlowSpacing.md),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  line(shownName, text(20, bold: true)),
                                  Divider(
                                    height: 8,
                                    color: ink.withValues(alpha: .3),
                                  ),
                                  if (school.isNotEmpty || showBlanks)
                                    line(
                                      school.isEmpty
                                          ? 'โรงเรียน ........'
                                          : school,
                                      text(GlowFontSize.tiny),
                                    ),
                                  if (school.isNotEmpty || showBlanks)
                                    Divider(
                                      height: 8,
                                      color: ink.withValues(alpha: .3),
                                    ),
                                  if (classYear.isNotEmpty || showBlanks)
                                    line(
                                      classYear.isEmpty
                                          ? 'ชั้นปี ........'
                                          : classYear,
                                      text(GlowFontSize.tiny),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (var i = 0; i < maxFireLevel; i++)
                            Padding(
                              padding: const EdgeInsets.only(
                                right: GlowSpacing.xs,
                              ),
                              child: Transform.rotate(
                                // A stamp is never pressed perfectly straight.
                                angle: i.isEven ? -0.12 : 0.1,
                                child: GlowSwap(
                                  child: CustomPaint(
                                    key: ValueKey(i < level),
                                    size: const Size.square(29),
                                    painter: FireStampPainter(
                                      stamped: i < level,
                                      empty: ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$firePoints แต้ม · สะสมคืนที่ดีไปด้วยกัน',
                        style: text(11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 2,
          bottom: 0,
          child: Transform.rotate(
            angle: .12,
            child: Container(
              width: 78,
              height: 78,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'ระดับไฟ',
                      style: text(10)
                          .copyWith(color: theme.colorScheme.onSurface),
                      maxLines: 1,
                    ),
                    GlowSwap(
                      child: Text(
                        '$level',
                        key: ValueKey(level),
                        style: text(24).copyWith(
                          color: theme.colorScheme.onSurface,
                          fontFamily: 'Fredoka',
                          height: 1.1,
                        ),
                      ),
                    ),
                    Text(
                      fireLevelNames[level],
                      style: text(10)
                          .copyWith(color: theme.colorScheme.onSurface),
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        for (var i = 0; i < maxCardStickers; i++)
          Positioned(
            right: _stickerSpots[i].right,
            top: _stickerSpots[i].top,
            child: Transform.rotate(
              angle: _stickerSpots[i].turn,
              child: SizedBox.square(
                dimension: 40,
                child: GlowSwap(
                  child: i < stickerIds.length
                      ? CardSticker(stickerIds[i], key: ValueKey(stickerIds[i]))
                      : const SizedBox.shrink(key: ValueKey('empty')),
                ),
              ),
            ),
          ),
      ],
    );

    return Semantics(
      label:
          'บัตรนักเรียน $shownName $school $classYear ไฟ ${fireLevelNames[level]} '
          '$firePoints แต้ม$moodWords',
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: studentCardSize.aspectRatio,
        child: FittedBox(
          child: SizedBox.fromSize(
            size: studentCardSize,
            // The card is a picture: the phone's text size scales it as a
            // whole through the space it gets, not line by line.
            child: MediaQuery.withNoTextScaling(child: face),
          ),
        ),
      ),
    );
  }
}
