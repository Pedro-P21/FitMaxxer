import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/main.dart';
import 'package:mobile/models/session_credentials.dart';
import 'package:mobile/providers/session_provider.dart';
import 'package:mobile/providers/theme_provider.dart';
import 'package:mobile/services/api_client.dart';
import 'package:mobile/services/theme_preference_store.dart';
import 'package:mobile/services/token_store.dart';
import 'package:mobile/theme/app_colors.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/widgets/app_select_field.dart';
import 'package:mobile/widgets/app_text_field.dart';

import 'logging_fixtures.dart';
import 'session_provider_test.dart'
    show MemoryTokenStore, savedProfile, token, credentialsJson;

class MemoryThemeStore implements ThemePreferenceStore {
  bool dark = false;
  bool fail = false;
  Completer<bool>? pendingRead;
  @override
  Future<bool> readDarkMode() async =>
      pendingRead == null ? dark : pendingRead!.future;
  @override
  Future<void> writeDarkMode(bool dark) async {
    if (fail) throw StateError('Unavailable');
    this.dark = dark;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'theme choice restores and storage failure rolls back with a retry',
    () async {
      final store = MemoryThemeStore();
      final theme = ThemeProvider(store: store);
      addTearDown(theme.dispose);
      expect(theme.mode, ThemeMode.light);
      await theme.setDark(true);
      expect(store.dark, isTrue);
      final reopened = ThemeProvider(store: store);
      addTearDown(reopened.dispose);
      await reopened.restore();
      expect(reopened.mode, ThemeMode.dark);
      store.fail = true;
      await theme.setDark(false);
      expect(theme.dark, isTrue);
      expect(theme.error, isNotNull);
      store.fail = false;
      await theme.setDark(false);
      expect(theme.mode, ThemeMode.light);
      expect(theme.error, isNull);
    },
  );

  test(
    'a late restored preference does not override a user selection',
    () async {
      final store = MemoryThemeStore()..pendingRead = Completer<bool>();
      final theme = ThemeProvider(store: store);
      addTearDown(theme.dispose);
      final pending = theme.restore();
      await theme.setDark(true);
      store.pendingRead!.complete(false);
      await pending;
      expect(theme.dark, isTrue);
    },
  );

  test(
    'logout removes credentials while keeping the device appearance',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final theme = DeviceThemePreferenceStore();
      final tokens = SecureTokenStore();
      await theme.writeDarkMode(true);
      await tokens.write(SessionCredentials.fromJson(credentialsJson(token())));
      await tokens.clear();
      expect(await tokens.read(), isNull);
      expect(await DeviceThemePreferenceStore().readDarkMode(), isTrue);
    },
  );

  testWidgets(
    'profile switch changes the whole app without losing navigation or login',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const previewDirectory = String.fromEnvironment('THEME_PREVIEW_DIR');
      if (previewDirectory.isNotEmpty) {
        await tester.runAsync(() async {
          final loader = FontLoader('Inter')
            ..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'));
          await loader.load();
          final icons = FontLoader('MaterialIcons')
            ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
          await icons.load();
        });
      }
      final store = MemoryThemeStore();
      final theme = ThemeProvider(store: store);
      var profileLoads = 0;
      final api = ApiClient(
        baseUrl: 'http://test',
        client: MockClient((r) async {
          if (r.url.path == '/api/profiles') {
            profileLoads++;
            return http.Response(
              jsonEncode({...savedProfile, 'userId': 'alexfit'}),
              200,
            );
          }
          if (r.url.path == '/api/foods') {
            return http.Response(
              jsonEncode({
                'items': [yogurtFood],
              }),
              200,
            );
          }
          return http.Response(jsonEncode(diaryJson(quantity: 150)), 200);
        }),
      );
      final credentials = MemoryTokenStore(token());
      final session = SessionProvider(api: api, store: credentials);
      addTearDown(() {
        session.dispose();
        api.close();
        theme.dispose();
      });
      final preview = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: preview,
          child: MyApp(session: session, themeProvider: theme),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('dark-mode-switch')),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Edit daily targets →')).dy,
        lessThan(tester.getTopLeft(find.text('Dark mode')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Dark mode')).dy,
        lessThan(tester.getTopLeft(find.text('Log out')).dy),
      );
      final loads = profileLoads;
      await tester.tap(find.byKey(const ValueKey('dark-mode-switch')));
      await tester.pumpAndSettle();
      expect(theme.mode, ThemeMode.dark);
      expect(store.dark, isTrue);
      expect(find.text('Dark mode'), findsOneWidget);
      expect(
        tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value,
        isTrue,
      );
      expect(
        Theme.of(tester.element(find.text('Dark mode'))).brightness,
        Brightness.dark,
      );
      expect(
        AppColors.of(tester.element(find.text('Dark mode'))).surface,
        AppPalette.dark.surface,
      );
      expect(session.stage, SessionStage.ready);
      expect(credentials.value, isNotNull);
      expect(profileLoads, loads);

      Future<void> capture(String name) async {
        const directory = String.fromEnvironment('THEME_PREVIEW_DIR');
        if (directory.isEmpty) return;
        final boundary =
            preview.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('$directory/$name.png');
          file.parent.createSync(recursive: true);
          file.writeAsBytesSync(data!.buffer.asUint8List());
          image.dispose();
        });
      }

      await capture('profile-dark');
      await tester.tap(find.text('Today').last);
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('Your meals'))).brightness,
        Brightness.dark,
      );
      await capture('today-dark');
      await tester.tap(find.text('Log food'));
      await tester.pumpAndSettle();
      expect(find.text('Find your food'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.text('Find your food'))).brightness,
        Brightness.dark,
      );
      await tester.enterText(find.byType(TextField).first, 'yogurt');
      await tester.tap(find.text('Search').last);
      await tester.pumpAndSettle();
      await capture('catalog-dark');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('dark input and dropdown surfaces use the active palette', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Column(
            children: [
              const AppTextField(label: 'Quantity'),
              AppSelectField(
                label: 'Meal',
                value: 'Breakfast',
                options: const {'Breakfast': 'Breakfast', 'Lunch': 'Lunch'},
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final dropdown = tester.widget<DropdownButton<String>>(
      find.byType(DropdownButton<String>),
    );
    expect(dropdown.dropdownColor, AppPalette.dark.surface);
    expect(dropdown.style!.color, AppPalette.dark.ink);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('Lunch'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
