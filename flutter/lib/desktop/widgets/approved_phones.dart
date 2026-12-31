import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;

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

/// Reads the list; changing it starts the program again with administrator
/// rights, so Windows asks the person at this computer.
class ApprovedPhoneStore {
  static final code = RegExp(r'^[0-9A-F]{4}(-[0-9A-F]{4}){3}$');

  static File get file => File(Platform.isWindows
      ? path.join(
          path.dirname(Platform.resolvedExecutable), 'approved-phones.json')
      : '/etc/mydesk/approved-phones.json');

  static Future<ApprovedPhoneList> read() async {
    try {
      return ApprovedPhoneList.parse(await file.readAsString());
    } on FileSystemException catch (_) {
      return ApprovedPhoneList.empty; // Nothing is approved yet.
    }
  }

  /// Returns an error to show, or an empty string.
  static Future<String> run(List<String> args) async {
    final exe = Platform.resolvedExecutable;
    try {
      final ProcessResult result;
      if (Platform.isWindows) {
        String quote(String s) => "'${s.replaceAll("'", "''")}'";
        result = await Process.run('powershell.exe', [
          '-NoProfile',
          '-NonInteractive',
          '-WindowStyle',
          'Hidden',
          '-Command',
          'Start-Process -Verb RunAs -Wait -FilePath ${quote(exe)} '
              '-ArgumentList ${args.map(quote).join(',')}',
        ]);
      } else {
        result = await Process.run('pkexec', [exe, ...args]);
      }
      return result.exitCode == 0
          ? ''
          : 'Administrator permission was not given, so nothing changed.';
    } on ProcessException catch (e) {
      return e.message;
    }
  }
}
