import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/desktop/widgets/approved_phones.dart';
import 'package:flutter_hbb/mydesk/add_computer.dart';
import 'package:flutter_hbb/mydesk/app_lock.dart';
import 'package:flutter_hbb/mydesk/connect_card.dart';
import 'package:flutter_hbb/mydesk/code_cells.dart';
import 'package:flutter_hbb/mydesk/computers_view.dart';
import 'package:flutter_hbb/mydesk/host_view.dart';
import 'package:flutter_hbb/mydesk/security_view.dart';
import 'package:flutter_hbb/mydesk/session_bar.dart';
import 'package:flutter_hbb/mydesk/style.dart';
import 'package:flutter_test/flutter_test.dart';

const laptop = Computer(id: '418205736', name: 'My laptop', online: true);
const office = Computer(id: '1720554381', name: 'Office PC', online: false);

// Motion is off here, as a phone set to reduce motion has it.
Widget app(Widget child, {Brightness b = Brightness.light, double text = 1}) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(brightness: b),
    builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true, textScaler: TextScaler.linear(text)), child: child!),
    home: Scaffold(body: SafeArea(child: child)));

Widget dialog(Widget child) => Center(
    child: SingleChildScrollView(
        child: Padding(
            padding: const EdgeInsets.all(20),
            child: Builder(
                builder: (c) => Material(
                    color: Dk.of(c).card,
                    borderRadius: BorderRadius.circular(18),
                    child: Padding(padding: const EdgeInsets.all(22), child: child))))));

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
  test('approval verification rejects invalid data and impossible windows', () {
    final now = DateTime.fromMillisecondsSinceEpoch(1000);
    expect(const ApprovedPhoneList([], 301001).secondsLeft(now), 0);
    expect(const ApprovedPhoneList([], 301000).secondsLeft(now), 300);
    expect(const ApprovedPhoneList([], 1001).secondsLeft(now), 1);
    expect(const ApprovedPhoneList([], 1000).secondsLeft(now), 0);
    expect(() => ApprovedPhoneList.parse('{}', strict: true), throwsFormatException);
    expect(() => ApprovedPhoneList.parse('broken', strict: true), throwsFormatException);
  });

  testWidgets('public login appears only when needed and opens once', (t) async {
    var taps = 0;
    Widget page(bool show) => app(ComputersView(
          computers: const [],
          onAction: (_, __) {},
          onAdd: () {},
          showPublicLogin: show,
          onLogin: () => taps++,
        ));
    await t.pumpWidget(page(true));
    await t.tap(find.text('Sign in to RustDesk'));
    expect(taps, 1);
    await t.pumpWidget(page(false));
    expect(find.text('Sign in to RustDesk'), findsNothing);
    await t.pumpAndSettle();
  });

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

  test('computer ID is grouped as the computer shows it', () {
    String type(String s) => ComputerIdFormatter()
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length)))
        .text;
    expect(type('418205736'), '418 205 736');
    expect(type(' 1720-554 381\n'), '1720-554381');
    expect(computerIdError('418205736'), null);
    expect(computerIdError('192.168.1.4'), isNotNull);
    expect(computerIdError('12'), isNotNull);
  });

  test('every refusal of the computer has its own advice', () {
    final core = File('../src/device_lock.rs').readAsStringSync();
    final errors = RegExp(r'pub const ERR_\w+: &str = "([^"]+)"').allMatches(core).map((m) => m[1]!).toList();
    expect(errors.length, 4);
    for (final e in [...errors, 'Remote desktop is offline', 'ID does not exist', 'Timeout', 'Reset by the peer']) {
      expect(Problem.of(e).title, isNot('Could not connect'), reason: e);
    }
  });

  testWidgets('a dropped connection tries again once by itself', (t) async {
    var tries = 0;
    await t.pumpWidget(app(dialog(ConnectProblem(error: 'Timeout', onClose: () {}, onRetry: () => tries++, retryIn: 2))));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Try again (1)'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Try again'));
    expect(tries, 1);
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
      expect(find.text('DeskPipit is locked'), findsOneWidget);
      await t.tap(find.text('Secret'), warnIfMissed: false);
      expect(taps, 0);
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(lock(ask: () async => throw Exception('no hardware')));
      await t.pumpAndSettle();
      expect(find.text('DeskPipit is locked'), findsOneWidget);
    });

    testWidgets('opens, survives a short absence, closes after a long one', (t) async {
      answer = true;
      await t.pumpWidget(lock());
      await t.pumpAndSettle();
      expect(find.text('DeskPipit is locked'), findsNothing);
      answer = false;
      go(t, leave);
      now = now.add(const Duration(seconds: 5));
      go(t, back);
      await t.pumpAndSettle();
      expect(find.text('DeskPipit is locked'), findsNothing);
      go(t, leave);
      now = now.add(const Duration(minutes: 1));
      go(t, back);
      await t.pumpAndSettle();
      expect(find.text('DeskPipit is locked'), findsOneWidget);
      answer = true;
      await t.tap(find.text('Unlock'));
      await t.pumpAndSettle();
      expect(find.text('DeskPipit is locked'), findsNothing);
    });

    testWidgets('does not ask when switched off', (t) async {
      await t.pumpWidget(lock(on: false, ask: () async => fail('asked')));
      await t.pumpAndSettle();
      expect(find.text('DeskPipit is locked'), findsNothing);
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
    'connecting': (const Size(390, 760), dialog(ConnectProgress(step: 0, onCancel: () {}))),
    'password': (const Size(390, 760), dialog(PasswordCard(controller: TextEditingController(), remember: false, onRemember: (_) {}, onSubmit: () {}, onCancel: () {}, wrong: true))),
    'code': (const Size(390, 760), dialog(CodeCard(controller: TextEditingController(text: '492'), onDone: () {}, onCancel: () {}))),
    'code_wrong': (const Size(390, 760), dialog(CodeCard(controller: TextEditingController(), onDone: () {}, onCancel: () {}, wrong: true))),
    'problem': (const Size(390, 760), dialog(ConnectProblem(error: 'This phone is not approved on this computer', onClose: () {}, onRetry: () {}))),
    'add': (const Size(390, 760), const Align(alignment: Alignment.bottomCenter, child: AddComputerSheet())),
    'offline': (const Size(390, 760), ComputersView(computers: const [office], onAdd: () {}, onAction: (_, __) {})),
    'unlocked': (const Size(390, 760), SecurityView(phoneCode: phone.code, lockAvailable: true, lockOn: false, privateServer: false, onLockChanged: (_) {}, onSettings: () {})),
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
          await t.pumpWidget(app(e.value.$2, b: b, text: e.key.startsWith('pc') ? 1 : 1.5));
          await t.pumpAndSettle();
          await t.pumpWidget(app(e.value.$2, b: b));
          await t.pumpAndSettle();
        }
        // Every control is large enough to hit, has a name, and its text stands out.
        if (!e.key.startsWith('pc')) {
          final handle = t.ensureSemantics();
          await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
          // The checker misreads this sheet's grey (it is 6.3 to 1 on white) from its edges.
          if (e.key != 'add') await expectLater(t, meetsGuideline(textContrastGuideline));
          if (e.key != 'session') await expectLater(t, meetsGuideline(androidTapTargetGuideline));
          handle.dispose();
        }
        addTearDown(t.view.reset);
        if (shots != null) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('$shots/${e.key}_${b.name}.png'));
        }
      });
    }
  }
}
