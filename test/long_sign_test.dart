import 'dart:ui' as ui;
import 'package:showmyname/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showmyname/features/display/display_screen.dart';
import 'package:showmyname/features/display/widgets/effect_sign.dart';
import 'package:showmyname/models/sign_config.dart';
import 'package:showmyname/models/sign_mode.dart';

void main() {
  for (final size in [const Size(320, 568), const Size(740, 320)]) {
    for (final effect in [
      null,
      ConcertTextEffect.neonGlow,
      ConcertTextEffect.pulse,
      ConcertTextEffect.wave
    ]) {
      testWidgets('Full centered sign $size $effect', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        const word = 'ExtraordinariamenteLarguísimaSinEspacios';
        const message = 'Hola\n$word\nBienvenida\nSofía\nVIP';
        for (final preview in [true, false]) {
          await tester.pumpWidget(MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(2)),
                child: child!),
            home: DisplayScreen(
                preview: preview,
                config: SignConfig(
                  message: message,
                  usageMode: effect == null
                      ? SignUsageMode.airport
                      : SignUsageMode.concert,
                  signType:
                      effect == null ? SignType.textOnly : SignType.textMotion,
                  concertTextEffect: effect ?? ConcertTextEffect.simple,
                  fontScale: 5,
                )),
          ));
          await tester.pump(const Duration(milliseconds: 1250));
          final texts = find.descendant(
              of: find.byType(EffectSign), matching: find.byType(RichText));
          expect(texts, findsWidgets);
          if (effect == ConcertTextEffect.wave) {
            final letters = tester
                .widgetList<RichText>(texts)
                .map((w) => w.text.toPlainText())
                .join();
            expect(letters, message.replaceAll('\n', ''));
            for (final element in texts.evaluate()) {
              final box = element.renderObject! as RenderBox;
              final rect = MatrixUtils.transformRect(
                  box.getTransformTo(null), box.paintBounds);
              expect((Offset.zero & size).contains(rect.topLeft), isTrue);
              expect((Offset.zero & size).contains(rect.bottomRight), isTrue);
            }
          } else {
            final paragraph = tester.renderObject<RenderParagraph>(texts.first);
            expect(paragraph.didExceedMaxLines, isFalse);
            var start = 0;
            for (final line in message.split('\n')) {
              final boxes = paragraph.getBoxesForSelection(TextSelection(
                  baseOffset: start, extentOffset: start + line.length));
              expect(boxes, hasLength(1), reason: line);
              final rect = MatrixUtils.transformRect(
                  paragraph.getTransformTo(null), boxes.single.toRect());
              expect(rect.center.dx, closeTo(size.width / 2, 1));
              expect(rect.left, greaterThan(0));
              expect(rect.top, greaterThan(0));
              expect(rect.bottom, lessThan(size.height));
              start += line.length + 1;
            }
            expect(
                tester.getCenter(texts.first).dy, closeTo(size.height / 2, 1));
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 6));
        }
      });
    }
  }

  testWidgets('LED paints all five lines inside a centered safe area',
      (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
            data: const MediaQueryData(viewPadding: EdgeInsets.only(left: 48)),
            child: Center(
                child: RepaintBoundary(
                    key: key,
                    child: SizedBox(
                        width: 360,
                        height: 200,
                        child: EffectSign(
                            config: SignConfig(
                          message:
                              'VIP\nVIP\nExtraordinariamenteLarguísimaSinEspacios\nVIP\nVIP',
                          ledColor: Colors.red,
                          backgroundColor: Colors.black,
                          usageMode: SignUsageMode.concert,
                          signType: SignType.textMotion,
                          concertTextEffect: ConcertTextEffect.ledDotMatrix,
                          fontScale: 5,
                        ))))))));
    final boundary =
        tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    final pixels = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return data!.buffer.asUint8List();
    });
    final rows = <int>[];
    for (var y = 0; y < 600; y++) {
      final lit = <int>[];
      for (var x = 0; x < 1080; x++) {
        final offset = (1080 * y + x) * 4;
        if (pixels![offset] > pixels[offset + 1] + 80) lit.add(x);
      }
      if (lit.isEmpty) continue;
      expect(lit.first, greaterThan(144));
      expect(lit.first + lit.last, closeTo(1079, 4));
      rows.add(y);
    }
    expect(rows, isNotEmpty);
    expect(rows.first + rows.last, closeTo(599, 6));
    expect(rows.last - rows.first, greaterThan(70));
  });

  testWidgets('Marquee fits a long word and continues past five seconds',
      (tester) async {
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
            child: SizedBox(
                width: 320,
                height: 180,
                child: EffectSign(
                    config: SignConfig(
                  message:
                      'Bienvenida ExtraordinariamenteLarguísimaSinEspacios',
                  usageMode: SignUsageMode.concert,
                  signType: SignType.textMotion,
                  concertTextEffect: ConcertTextEffect.marquee,
                  fontScale: 5,
                  marqueeSpeed: 40,
                ))))));
    final text = find.byType(RichText).first;
    final p = tester.renderObject<RenderParagraph>(text);
    final word = p
        .getBoxesForSelection(TextSelection(
            baseOffset: 11, extentOffset: p.text.toPlainText().length))
        .single;
    expect(word.right - word.left, lessThan(320));
    await tester.pump(const Duration(milliseconds: 4950));
    final x = tester.getTopLeft(text).dx;
    await tester.pump(const Duration(milliseconds: 100));
    expect((tester.getTopLeft(text).dx - x).abs(), closeTo(4, 0.1));
  });
}
