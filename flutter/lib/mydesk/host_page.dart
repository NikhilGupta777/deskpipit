import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common.dart';
import '../common/widgets/dialog.dart';
import '../consts.dart';
import '../desktop/pages/desktop_home_page.dart';
import '../desktop/pages/desktop_tab_page.dart';
import '../desktop/widgets/approved_phones.dart';
import '../models/platform_model.dart';
import '../models/state_model.dart';
import '../utils/multi_window_manager.dart';
import 'host_view.dart';

class HostPage extends StatefulWidget {
  const HostPage({Key? key, required this.onSized}) : super(key: key);

  /// The window follows the height of this page.
  final VoidCallback onSized;

  @override
  State<HostPage> createState() => _HostPageState();
}

class _HostPageState extends State<HostPage> {
  Timer? _timer;
  var _list = ApprovedPhoneList.empty;
  var _error = '';
  var _hasPassword = false;
  var _hasCode = false;
  var _online = false;
  var _stopped = false;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await ApprovedPhoneStore.read();
    final password =
        await bind.mainGetCommon(key: 'permanent-password-set') == 'true';
    var online = false;
    try {
      final status = jsonDecode(await bind.mainGetConnectStatus());
      online = status['status_num'] == 1;
      if (!mounted) return;
      stateGlobal.videoConnCount.value = status['video_conn_count'] as int;
    } catch (_) {}
    if (!mounted) return;
    stateGlobal.svcStatus.value = online ? SvcStatus.ready : SvcStatus.notReady;
    final stopped = await mainGetBoolOption(kOptionStopService);
    if (!mounted) return;
    setState(() {
      _online = online;
      _stopped = stopped;
      _list = list;
      _hasPassword = password;
      _hasCode = bind.mainHasValid2FaSync();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onSized();
    });
  }

  Future<void> _admin(List<String> args) async {
    _error = await ApprovedPhoneStore.run(args);
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) => HostView(
        id: gFFI.serverModel.serverId.text,
        online: _online,
        stopped: _stopped,
        onStart: () => start_service(true),
        installed: !isWindows || bind.mainIsInstalled(),
        hasPassword: _hasPassword,
        hasCode: _hasCode,
        list: _list,
        now: DateTime.now(),
        error: _error,
        onInstall: () async {
          await rustDeskWinManager.closeAllSubWindows();
          bind.mainGotoInstall();
        },
        onPassword: () => setPasswordDialog(),
        onCode: () => change2fa(callback: _load),
        onPair: () => _admin(['--pair-phone']),
        onRemove: (p) {
          if (ApprovedPhoneStore.code.hasMatch(p.code)) {
            _admin(['--remove-phone', p.code]);
          }
        },
        onBlockAll: () => _admin(['--block-all-phones']),
        onSettings: DesktopTabPage.onAddSetting,
        onCopyId: () {
          Clipboard.setData(
              ClipboardData(text: gFFI.serverModel.serverId.text));
          showToast('Computer ID copied');
        },
      );
}
