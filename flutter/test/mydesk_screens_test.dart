import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/desktop/widgets/approved_phones.dart';
import 'package:flutter_hbb/mydesk/app_lock.dart';
import 'package:flutter_hbb/mydesk/code_cells.dart';
import 'package:flutter_hbb/mydesk/computers_view.dart';
import 'package:flutter_hbb/mydesk/host_view.dart';
import 'package:flutter_hbb/mydesk/security_view.dart';
import 'package:flutter_hbb/mydesk/session_bar.dart';
import 'package:flutter_test/flutter_test.dart';

const laptop = Computer(id: '418205736', name: 'My laptop', online: true);
const office = Computer(id: '1720554381', name: 'Office PC', online: false);

Widget app(Widget child, {Brightness b = Brightness.light}) => MaterialApp(
    debugShowCheckedModeBanner: false, theme: ThemeData(brightness: b), home: Scaffold(body: SafeArea(child: child)));

Widget host({bool ready = true, List<ApprovedPhone> phones = const [], int until = 0, VoidCallback? onPair}) => HostView(
      id: '418 205 736',
      online: true,
      stopped: false,
      onStart: () {},
      installed: ready,
      hasPassword: ready,
      hasCode: ready,
      list: ApprovedPhoneList(phones, until),
      now: DateTime.fromMillisecondsSinceEpoch(1000),
      error: '',
      onInstall: () {},
      onPassword: () {},
      onCode: () {},
      onPair: onPair ?? () {},
      onRemove: (_) {},
      onBlockAll: () {},
      onSettings: () {},
      onCopyId: () {},
    );

const phone = ApprovedPhone('Pixel 9', '9F2C-11A0-4BD7-E583');

void main() {
  setUpAll(() async {
    Future<void> font(String family, List<String> files) async {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(File(f).readAsBytes().then((b) => ByteData.sublistView(b)));
      }
      await loader.load();
    }

    await font('IBM Plex Sans', [
      for (final w in ['Regular', 'Medium', 'SemiBold']) 'assets/fonts/IBMPlexSans-$w.ttf'
    ]);
    await font('IBM Plex Mono', ['assets/fonts/IBMPlexMono-Medium.ttf']);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      await font('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
    }
  });

  testWidgets('computers: the online one leads and actions reach it', (t) async {
    final got = <(String, ComputerAction)>[];
    await t.pumpWidget(app(ComputersView(
        computers: const [office, laptop], onAdd: () {}, onAction: (e, a) => got.add((e.id, a)))));
    expect(find.text('418 205 736'), findsOneWidget);
    await t.tap(find.text('Connect'));
    await t.tap(find.byTooltip('Files'));
    await t.tap(find.text('Wake'));
    expect(got, [
      ('418205736', ComputerAction.connect),
      ('418205736', ComputerAction.files),
      ('1720554381', ComputerAction.wake)
    ]);
  });

  testWidgets('PC: pairing is offered only after password and code are set', (t) async {
    var pairs = 0;
    await t.pumpWidget(app(SingleChildScrollView(child: host(ready: false, onPair: () => pairs++))));
    await t.tap(find.text('Approve a phone'), warnIfMissed: false);
    expect(pairs, 0);
    await t.pumpWidget(app(SingleChildScrollView(child: host(onPair: () => pairs++))));
    await t.ensureVisible(find.text('Approve a phone'));
    await t.tap(find.text('Approve a phone'));
    expect(pairs, 1);
  });

  testWidgets('code: digits only, sends once at six', (t) async {
    var sent = 0;
    final text = TextEditingController();
    await t.pumpWidget(app(CodeCells(controller: text, onDone: () => sent++)));
    await t.enterText(find.byType(TextField), '12a34');
    expect((text.text, sent), ('1234', 0));
    await t.enterText(find.byType(TextField), '123456');
    expect((text.text, sent), ('123456', 1));
  });

  group('app lock', () {
    var now = DateTime(2027);
    var answer = false;
    var taps = 0;
    Widget lock({bool on = true, Future<bool> Function()? ask}) => MaterialApp(
          home: AppLock(
            enabled: () async => on,
            authenticate: ask ?? () async => answer,
            clock: () => now,
            child: Material(child: Center(child: TextButton(onPressed: () => taps++, child: const Text('Secret')))),
          ),
        );
    void go(WidgetTester t, List<AppLifecycleState> states) {
      for (final s in states) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
    }

    const leave = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];
    const back = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];

    testWidgets('stays closed on a refusal or an error', (t) async {
      answer = false;
      taps = 0;
      await t.pumpWidget(lock());
      await t.pumpAndSettle();
      expect(find.text('MyDesk is locked'), findsOneWidget);
      await t.tap(find.text('Secret'), warnIfMissed: false);
      expect(taps, 0);
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(lock(ask: () async => throw Exception('no hardware')));
      await t.pumpAndSettle();
      expect(find.text('MyDesk is locked'), findsOneWidget);
    });

    testWidgets('opens, survives a short absence, closes after a long one', (t) async {
      answer = true;
      await t.pumpWidget(lock());
      await t.pumpAndSettle();
      expect(find.text('MyDesk is locked'), findsNothing);
      answer = false;
      go(t, leave);
      now = now.add(const Duration(seconds: 5));
      go(t, back);
      await t.pumpAndSettle();
      expect(find.text('MyDesk is locked'), findsNothing);
      go(t, leave);
      now = now.add(const Duration(minutes: 1));
      go(t, back);
      await t.pumpAndSettle();
      expect(find.text('MyDesk is locked'), findsOneWidget);
      answer = true;
      await t.tap(find.text('Unlock'));
      await t.pumpAndSettle();
      expect(find.text('MyDesk is locked'), findsNothing);
    });

    testWidgets('does not ask when switched off', (t) async {
      await t.pumpWidget(lock(on: false, ask: () async => fail('asked')));
      await t.pumpAndSettle();
      expect(find.text('MyDesk is locked'), findsNothing);
    });
  });

  // Nothing may overflow on a small phone; a RenderFlex overflow fails the test.
  final shots = Platform.environment['MYDESK_SHOTS'];
  final screens = <String, (Size, Widget)>{
    'computers': (const Size(390, 760), ComputersView(computers: const [laptop, office], onAdd: () {}, onAction: (_, __) {})),
    'empty': (const Size(390, 760), ComputersView(computers: const [], onAdd: () {}, onAction: (_, __) {})),
    'security': (const Size(390, 760), SecurityView(phoneCode: phone.code, lockAvailable: true, lockOn: true, privateServer: false, onLockChanged: (_) {}, onSettings: () {})),
    'locked': (const Size(390, 760), AppLock(enabled: () async => true, authenticate: () async => false, child: const SizedBox.expand())),
    'session': (const Size(390, 760), Column(children: [
      const Expanded(child: ColoredBox(color: Color(0xFF17403A), child: SizedBox.expand())),
      SessionBar(onClose: () {}, onHide: () {}, keys: {for (final k in ['Esc', 'Tab', 'Enter', 'Win', 'Del', 'Ctrl+Alt+Del', 'Lock PC']) k: () {}}, tools: [
        SessionTool('Mouse', Icons.mouse, () {}, active: true),
        SessionTool('Keyboard', Icons.keyboard, () {}),
        SessionTool('Display', Icons.monitor, () {}),
        SessionTool('More', Icons.more_horiz, () {}),
      ]),
    ])),
    'code': (const Size(390, 760), Padding(padding: const EdgeInsets.all(20), child: Align(alignment: Alignment.topCenter, child: CodeCells(controller: TextEditingController(text: '492'), onDone: () {})))),
    'pc_setup': (const Size(420, 760), SingleChildScrollView(child: host(ready: false))),
    'pc_ready': (const Size(420, 760), SingleChildScrollView(child: host(phones: const [phone, ApprovedPhone('Second Android', '77B0-3C1E-A92F-0D46')]))),
  };
  for (final e in screens.entries) {
    for (final b in Brightness.values) {
      testWidgets('${e.key} fits, ${b.name}', (t) async {
        final sizes = [e.value.$1, if (!e.key.startsWith('pc')) const Size(320, 640)];
        for (final size in sizes.reversed) {
          t.view.physicalSize = size * 2;
          t.view.devicePixelRatio = 2;
          await t.pumpWidget(app(e.value.$2, b: b));
          await t.pumpAndSettle();
        }
        addTearDown(t.view.reset);
        if (shots != null) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('$shots/${e.key}_${b.name}.png'));
        }
      });
    }
  }
}
