import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;

/// The phones that may control this computer.
///
/// This panel only reads the list. Changing it starts the program again with
/// administrator rights, so Windows asks the person at this computer.
class ApprovedPhones extends StatefulWidget {
  const ApprovedPhones({Key? key}) : super(key: key);

  @override
  State<ApprovedPhones> createState() => _ApprovedPhonesState();
}

class ApprovedPhone {
  final String name;
  final String code;
  const ApprovedPhone(this.name, this.code);
}

class ApprovedPhoneList {
  final List<ApprovedPhone> phones;
  final int pairingUntil;
  const ApprovedPhoneList(this.phones, this.pairingUntil);

  static const empty = ApprovedPhoneList([], 0);

  static ApprovedPhoneList parse(String text) {
    try {
      final data = jsonDecode(text) as Map<String, dynamic>;
      final phones = (data['phones'] as List? ?? [])
          .cast<Map<String, dynamic>>()
          .map((p) =>
              ApprovedPhone('${p['name'] ?? ''}', '${p['code'] ?? ''}'))
          .toList();
      return ApprovedPhoneList(phones, data['pairing_until'] as int? ?? 0);
    } catch (_) {
      return empty;
    }
  }

  int secondsLeft(DateTime now) {
    final left = (pairingUntil - now.millisecondsSinceEpoch) ~/ 1000;
    return left < 0 ? 0 : left;
  }
}

class _ApprovedPhonesState extends State<ApprovedPhones> {
  static final _code = RegExp(r'^[0-9A-F]{4}(-[0-9A-F]{4}){3}$');
  ApprovedPhoneList _list = ApprovedPhoneList.empty;
  String _error = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  File get _file => File(Platform.isWindows
      ? path.join(
          path.dirname(Platform.resolvedExecutable), 'approved-phones.json')
      : '/etc/mydesk/approved-phones.json');

  Future<void> _load() async {
    var list = ApprovedPhoneList.empty;
    try {
      list = ApprovedPhoneList.parse(await _file.readAsString());
    } on FileSystemException catch (_) {
      // Nothing is approved yet.
    }
    if (mounted) setState(() => _list = list);
  }

  Future<void> _runAsAdmin(List<String> args) async {
    final exe = Platform.resolvedExecutable;
    try {
      final ProcessResult result;
      if (Platform.isWindows) {
        String quote(String s) => "'${s.replaceAll("'", "''")}'";
        result = await Process.run('powershell.exe', [
          '-NoProfile',
          '-NonInteractive',
          '-Command',
          'Start-Process -Verb RunAs -Wait -FilePath ${quote(exe)} '
              '-ArgumentList ${args.map(quote).join(',')}',
        ]);
      } else {
        result = await Process.run('pkexec', [exe, ...args]);
      }
      _error = result.exitCode == 0 ? '' : 'Administrator permission was not given.';
    } on ProcessException catch (e) {
      _error = e.message;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).hintColor;
    final left = _list.secondsLeft(DateTime.now());
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Approved phones',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          if (_list.phones.isEmpty)
            Text('No phone can control this computer yet.',
                style: TextStyle(fontSize: 13, color: muted)),
          for (final phone in _list.phones)
            Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(phone.name.isEmpty ? 'Android' : phone.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14)),
                    Text(phone.code,
                        style: TextStyle(fontSize: 12, color: muted)),
                  ],
                ),
              ),
              TextButton(
                onPressed: _code.hasMatch(phone.code)
                    ? () => _runAsAdmin(['--remove-phone', phone.code])
                    : null,
                child: const Text('Remove'),
              ),
            ]),
          const SizedBox(height: 8),
          if (left > 0)
            Text(
              'Connect from the new phone now. '
              'Closes in ${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}.',
              style: const TextStyle(fontSize: 13),
            )
          else
            ElevatedButton(
              onPressed: () => _runAsAdmin(['--pair-phone']),
              child: const Text('Approve a phone'),
            ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_error,
                  style: TextStyle(
                      fontSize: 13, color: Theme.of(context).colorScheme.error)),
            ),
        ],
      ),
    );
  }
}
