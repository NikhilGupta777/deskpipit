import 'dart:async';

import 'package:flutter/material.dart';

import '../common.dart';
import '../mobile/pages/home_page.dart';
import '../models/peer_model.dart';
import '../models/platform_model.dart';
import '../models/state_model.dart';
import 'add_computer.dart';
import 'computers_view.dart';
import 'style.dart';

class ComputersPage extends StatefulWidget implements PageShape {
  ComputersPage({Key? key}) : super(key: key);
  @override
  final icon = const Icon(Icons.laptop_windows);
  @override
  final title = 'Computers';
  @override
  final appBarActions = <Widget>[];

  @override
  State<ComputersPage> createState() => _ComputersPageState();
}

class _ComputersPageState extends State<ComputersPage> {
  Timer? _timer;
  Peers get _model => gFFI.recentPeersModel;

  @override
  void initState() {
    super.initState();
    _model.addListener(_refresh);
    bind.mainLoadRecentPeers();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) => _askOnline());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _model.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    if (_model.event == UpdateEvent.load) _askOnline();
    setState(() {});
  }

  void _askOnline() {
    if (!stateGlobal.isInMainPage || _model.peers.isEmpty) return;
    bind.queryOnlines(ids: _model.peers.map((e) => e.id).toList());
  }

  @override
  Widget build(BuildContext context) => ComputersView(
        computers: [
          for (final p in _model.peers)
            Computer(
                id: p.id,
                name: p.alias.isNotEmpty
                    ? p.alias
                    : (p.hostname.isNotEmpty ? p.hostname : 'Computer'),
                online: p.online)
        ],
        onAdd: _add,
        onRefresh: () async {
          bind.mainLoadRecentPeers();
          _askOnline();
          await Future.delayed(const Duration(milliseconds: 700));
        },
        onAction: _act,
      );

  Future<void> _act(Computer e, ComputerAction action) async {
    switch (action) {
      case ComputerAction.connect:
        connect(context, e.id);
      case ComputerAction.files:
        connect(context, e.id, isFileTransfer: true);
      case ComputerAction.terminal:
        connect(context, e.id, isTerminal: true);
      case ComputerAction.wake:
        await bind.mainWol(id: e.id);
        showToast('Wake signal sent. It works on the same network only.');
      case ComputerAction.rename:
        final name = await _ask('Rename computer', 'Name', 'Save', e.name);
        if (name == null) return;
        await bind.mainSetPeerAlias(id: e.id, alias: name);
        bind.mainLoadRecentPeers();
      case ComputerAction.remove:
        if (await _sure(e) != true) return;
        await bind.mainRemovePeer(id: e.id);
        bind.mainLoadRecentPeers();
    }
  }

  Future<void> _add() async {
    final id = await askComputerId(context);
    if (id != null && mounted) connect(context, id);
  }

  Future<bool?> _sure(Computer e) => showDialog<bool>(
        context: context,
        builder: (context) {
          final c = Dk.of(context);
          return AlertDialog(
            backgroundColor: c.card,
            scrollable: true,
            title:
                Text('Remove ${e.name}?', style: c.text(20, FontWeight.w600)),
            content: Text(
                'It leaves this list and any saved password is deleted. The computer still approves this phone until you press Remove there.',
                style: c.text(16, FontWeight.w400, c.muted)),
            actions: [
              DkButton('Keep',
                  tone: DkTone.soft, onPressed: () => Navigator.pop(context)),
              DkButton('Remove',
                  tone: DkTone.bad,
                  onPressed: () => Navigator.pop(context, true)),
            ],
          );
        },
      );

  Future<String?> _ask(String title, String label, String done, String value) {
    final text = TextEditingController(text: value);
    return showDialog<String>(
      context: context,
      builder: (context) {
        final c = Dk.of(context);
        void finish() => Navigator.pop(context, text.text.trim());
        return AlertDialog(
          backgroundColor: c.card,
          title: Text(title, style: c.text(20, FontWeight.w600)),
          scrollable: true,
          content: TextField(
            controller: text,
            autofocus: true,
            autocorrect: false,
            style: c.text(18),
            decoration: dkField(c, label),
            onSubmitted: (_) => finish(),
          ),
          actions: [
            DkButton('Cancel',
                tone: DkTone.soft, onPressed: () => Navigator.pop(context)),
            DkButton(done, onPressed: finish),
          ],
        );
      },
    );
  }
}
