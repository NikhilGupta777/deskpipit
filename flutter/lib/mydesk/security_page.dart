import 'package:flutter/material.dart';

import '../mobile/pages/home_page.dart';
import '../mobile/pages/settings_page.dart';
import '../models/platform_model.dart';
import 'phone_lock.dart';
import 'security_view.dart';

class SecurityPage extends StatefulWidget implements PageShape {
  SecurityPage({Key? key}) : super(key: key);
  @override
  final icon = const Icon(Icons.shield_outlined);
  @override
  final title = 'Security';
  @override
  final appBarActions = <Widget>[];

  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage>
    with WidgetsBindingObserver {
  bool _available = true;
  bool _private = false;
  final _code = bind.mainGetCommonSync(key: 'mydesk-device-code');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final available = await PhoneLock.isAvailable();
    final public = await bind.mainIsUsingPublicServer();
    if (mounted) {
      setState(() {
        _available = available;
        _private = !public;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SecurityView(
        phoneCode: _code,
        lockAvailable: _available,
        lockOn: PhoneLock.wanted,
        privateServer: _private,
        onLockChanged: (on) async {
          await PhoneLock.set(on);
          if (mounted) setState(() {});
        },
        onSettings: () {
          final page = SettingsPage();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => Scaffold(
                appBar: AppBar(
                    title: const Text('Settings'), actions: page.appBarActions),
                body: page,
              ),
            ),
          );
        },
      );
}
