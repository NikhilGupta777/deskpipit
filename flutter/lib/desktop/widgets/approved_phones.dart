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

  static ApprovedPhoneList parse(String text, {bool strict = false}) {
    try {
      final data = jsonDecode(text) as Map<String, dynamic>;
      if (strict && (data['phones'] is! List || data['pairing_until'] is! int)) {
        throw const FormatException('Incomplete approval data');
      }
      final phones = (data['phones'] as List? ?? [])
          .cast<Map<String, dynamic>>()
          .map((p) =>
              ApprovedPhone('${p['name'] ?? ''}', '${p['code'] ?? ''}'))
          .toList();
      return ApprovedPhoneList(phones, data['pairing_until'] as int? ?? 0);
    } catch (_) {
      if (strict) throw const FormatException('Invalid approval data');
      return empty;
    }
  }

  int secondsLeft(DateTime now) {
    final ms = pairingUntil - now.millisecondsSinceEpoch;
    if (ms <= 0 || ms > 300000) return 0;
    return (ms + 999) ~/ 1000;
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
    if (args.isEmpty) return 'No action selected.';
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
          'Start-Process -ErrorAction Stop -Verb RunAs -Wait -FilePath ${quote(exe)} '
              '-ArgumentList ${args.map(quote).join(',')}',
        ]);
      } else {
        result = await Process.run('pkexec', [exe, ...args]);
      }
      if (result.exitCode != 0) {
        return 'Administrator action failed. Check the approved phones list.';
      }
      // Starting an elevated process does not prove the service saved the change.
      final saved = ApprovedPhoneList.parse(await file.readAsString(), strict: true);
      if (args.first == '--pair-phone' && saved.secondsLeft(DateTime.now()) == 0) {
        return 'Pairing did not open. Check the installed app and the five-phone limit.';
      }
      if (args.first == '--remove-phone' && saved.phones.any((p) => p.code == args.last)) {
        return 'The phone is still approved. Try again from the installed app.';
      }
      if (args.first == '--block-all-phones' &&
          (saved.phones.isNotEmpty || saved.pairingUntil != 0)) {
        return 'Blocking failed. Check the approved phones list.';
      }
      return '';
    } on FileSystemException {
      return 'Could not verify the change. Check the installed app and permissions.';
    } on FormatException {
      return 'Could not verify the change. The approval file is unreadable.';
    } on ProcessException catch (e) {
      return e.message;
    }
  }
}
