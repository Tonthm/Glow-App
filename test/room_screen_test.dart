import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glow/core/card_config.dart';
import 'package:glow/data/card_repository.dart';
import 'package:glow/data/database.dart';
import 'package:glow/data/wallet_repository.dart';
import 'package:glow/features/room/room_screen.dart';
import 'package:glow/providers.dart';
import 'package:glow/services/app_clock.dart';
import 'package:glow/theme/app_theme.dart';
import 'package:glow/theme/widgets/student_card.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<T> _read<T>(WidgetTester tester, Future<T> Function() query) async {
  late T result;
  var done = false;
  query().then((value) {
    result = value;
    done = true;
  });
  for (var i = 0; i < 100 && !done; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(done, isTrue, reason: 'database query did not finish');
  return result;
}

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'card collection buys, equips and edits on small phone ($dark)',
      (tester) async {
        useSmallPhone(tester);
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final wallet = WalletRepository(db);
        final cards = CardRepository(db, wallet);
        final now = DateTime(2026, 11, 28, 20);
        await tester.runAsync(() async {
          await wallet.addCoins(120);
          await cards.saveDetails(
            displayName: 'ชื่อของฉัน',
            school: 'โรงเรียนของฉัน',
            classYear: 'ม.6',
            avatarId: defaultAvatarId,
          );
        });
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
              clockProvider.overrideWithValue(() => now),
            ],
            child: MaterialApp(
              theme: dark ? GlowAppTheme.dark() : GlowAppTheme.light(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: const RoomScreen(),
            ),
          ),
        );
        await settle(tester);
        await settle(tester);
        expect(tester.takeException(), isNull);
        expect(
          tester.widget<StudentCard>(find.byType(StudentCard)).name,
          'ชื่อของฉัน',
        );
        await tapOn(tester, find.text('ร้านค้า'));
        await tapOn(tester, find.bySemanticsLabel('ดาวยิ้ม 40 เหรียญ'));
        expect(find.text('ซื้อดาวยิ้ม ราคา 40 เหรียญ'), findsOneWidget);
        await tapOn(tester, find.text('ยกเลิก'));
        expect(find.text('ซื้อดาวยิ้ม ราคา 40 เหรียญ'), findsNothing);
        expect((await _read(tester, wallet.get)).coins, 120);
        await tapOn(tester, find.bySemanticsLabel('ดาวยิ้ม 40 เหรียญ'));
        await tapOn(tester, find.text('ซื้อ', skipOffstage: false));
        expect((await _read(tester, wallet.get)).coins, 80);
        await tapOn(tester, find.text('ของฉัน'));
        await tapOn(tester, find.bySemanticsLabel('ดาวยิ้ม'));
        expect((await _read(tester, cards.get)).stickerIds, 'sticker_star');
        expect(
          tester.widget<StudentCard>(find.byType(StudentCard)).stickerIds,
          ['sticker_star'],
        );
        await tapOn(tester, find.bySemanticsLabel('ดาวยิ้ม ใช้อยู่'));
        expect((await _read(tester, cards.get)).stickerIds, '');
        await tapOn(tester, find.text('แก้โปรไฟล์ รูป และอวตาร'));
        expect(find.text('โปรไฟล์และบัตร'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await closeDatabase(tester, db);
      },
    );
  }
}
