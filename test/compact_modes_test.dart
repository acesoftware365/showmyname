import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:showmyname/features/home/home_screen.dart';
import 'package:showmyname/l10n/app_localizations.dart';

void main() {
  testWidgets('All modes keep actions visible in a short narrow window',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'is_pro_real_v1': true,
      'plan_preview_override_v1': 'pro',
    });

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      locale: const Locale('es'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomeScreen(),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));

    await tester.tap(find.byKey(const ValueKey('edit-from-preview')));
    await tester.pump();
    final field = find.byKey(const ValueKey('sign-text-field'));
    await tester.enterText(field, 'Hola Sofía');
    await tester.tap(find.byKey(const ValueKey('close-compact-editor')));
    await tester.pump();
    expect(find.text('Hola Sofía'), findsOneWidget);
    final dock = find.byKey(const ValueKey('mode-dock'));
    for (final mode in [
      'airport',
      'event',
      'colorWave',
      'handwriting',
      'logo'
    ]) {
      final tab = find.byKey(ValueKey('mode-$mode'));
      await tester.pump(const Duration(milliseconds: 350));
      if (tab.hitTestable().evaluate().isEmpty) {
        await tester.drag(dock, const Offset(-170, 0));
      }
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(tab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull, reason: mode);
      if (mode == 'handwriting' || mode == 'logo') {
        expect(find.byKey(const ValueKey('create-from-preview')).hitTestable(),
            findsOneWidget);
        for (final key in ['show-sign', 'share-created-image']) {
          expect(
              tester.widget<FilledButton>(find.byKey(ValueKey(key))).onPressed,
              isNull);
        }
      }
      for (final key in [
        'show-sign',
        'share-created-image',
        switch (mode) {
          'event' => 'edit-concert',
          'logo' => 'edit-logo',
          'handwriting' => 'edit-handwriting',
          _ => 'open-compact-editor',
        }
      ]) {
        final action = find.byKey(ValueKey(key));
        expect(action.hitTestable(), findsOneWidget, reason: '$mode $key');
        expect(tester.getRect(action).bottom,
            lessThanOrEqualTo(tester.getRect(dock).top),
            reason: '$mode $key');
      }
    }
  });
}
