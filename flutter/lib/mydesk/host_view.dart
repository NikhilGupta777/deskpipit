import 'package:flutter/material.dart';
import '../desktop/widgets/approved_phones.dart';
import 'style.dart';

/// The Windows window. Everything still missing before a phone can connect is listed first.
class HostView extends StatelessWidget {
  const HostView({
    Key? key,
    required this.id,
    required this.online,
    required this.stopped,
    required this.onStart,
    required this.installed,
    required this.hasPassword,
    required this.hasCode,
    required this.list,
    required this.now,
    required this.error,
    required this.onInstall,
    required this.onPassword,
    required this.onCode,
    required this.onPair,
    required this.onRemove,
    required this.onBlockAll,
    required this.onSettings,
    required this.onCopyId,
  }) : super(key: key);

  final String id, error;
  final bool online, stopped, installed, hasPassword, hasCode;
  final ApprovedPhoneList list;
  final DateTime now;
  final VoidCallback onStart,
      onInstall,
      onPassword,
      onCode,
      onPair,
      onBlockAll,
      onSettings,
      onCopyId;
  final void Function(ApprovedPhone) onRemove;

  static const width = 420.0;

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    final ready = installed && !stopped && hasPassword && hasCode;
    final left = list.secondsLeft(now);
    return Container(
      width: width,
      color: c.ground,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
              child: Text(
                  !ready
                      ? 'Finish setting up'
                      : list.phones.isEmpty
                          ? 'Approve your phone'
                          : 'This PC is ready',
                  style: c.text(24, FontWeight.w600))),
          IconButton(
              tooltip: 'Settings',
              onPressed: onSettings,
              icon: Icon(Icons.settings_outlined, color: c.muted)),
        ]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          decoration: BoxDecoration(
              color: Dk.banner, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Computer ID',
                        style: c.text(
                            14, FontWeight.w400, const Color(0xFFC9DDD6))),
                    SelectableText(id, style: c.digits(28, Colors.white)),
                    const SizedBox(height: 4),
                    Row(children: [
                      Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: online
                                  ? const Color(0xFF5FC3A5)
                                  : const Color(0xFFF0B755))),
                      const SizedBox(width: 8),
                      Text(
                          online
                              ? 'Connected to the server'
                              : 'Connecting to the server',
                          style: c.text(
                              14, FontWeight.w400, const Color(0xFFC9DDD6))),
                    ]),
                  ]),
            ),
            IconButton(
                tooltip: 'Copy ID',
                onPressed: onCopyId,
                icon: const Icon(Icons.copy_outlined, color: Colors.white)),
          ]),
        ),
        const SizedBox(height: 12),
        DkCard(
          child: Column(children: [
            if (!installed)
              DkRow(
                  title: 'Install DeskPipit',
                  note: 'Phones can connect only after it is installed',
                  trailing: DkButton('Install', onPressed: onInstall)),
            if (installed && stopped)
              DkRow(
                  title: 'DeskPipit is stopped',
                  note: 'No phone can connect',
                  trailing: DkButton('Start', onPressed: onStart)),
            DkRow(
                title: 'Password',
                note: hasPassword
                    ? 'Set'
                    : 'Choose a long one that you use nowhere else',
                trailing: DkButton(hasPassword ? 'Change' : 'Set',
                    tone: hasPassword ? DkTone.soft : DkTone.primary,
                    onPressed: onPassword)),
            DkRow(
                title: 'Google Authenticator',
                note: hasCode
                    ? 'A code is asked at every new sign-in'
                    : 'Phone access stays off until this is on',
                last: true,
                trailing: hasCode
                    ? Text('On', style: c.text(15, FontWeight.w600, c.green))
                    : DkButton('Set up', onPressed: onCode)),
          ]),
        ),
        const SizedBox(height: 18),
        Text('Approved phones', style: c.text(16, FontWeight.w600)),
        const SizedBox(height: 8),
        DkCard(
          child: Column(children: [
            if (list.phones.isEmpty)
              const DkRow(
                  title: 'None yet',
                  note: 'No phone can control this PC',
                  last: true),
            for (final p in list.phones)
              DkRow(
                title: p.name.isEmpty ? 'Android' : p.name,
                note: p.code,
                last: p == list.phones.last,
                trailing: DkButton('Remove',
                    tone: DkTone.bad, onPressed: () => onRemove(p)),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        if (list.phones.length >= 5)
          Text('Remove a phone before adding another.',
              style: c.text(15, FontWeight.w500, c.warnInk)),
        if (left > 0)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: c.warnBg, borderRadius: BorderRadius.circular(14)),
            child: Text(
                'Connect from the new phone now. Closes in ${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}.',
                style: c.text(15, FontWeight.w500, c.warnInk)),
          )
        else
          Row(children: [
            Expanded(
                child: DkButton('Approve a phone',
                    height: 48,
                    onPressed: ready && list.phones.length < 5 ? onPair : null)),
            if (list.phones.isNotEmpty) ...[
              const SizedBox(width: 10),
              DkButton('Block all',
                  tone: DkTone.bad, height: 48, onPressed: onBlockAll),
            ],
          ]),
        if (error.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(error, style: c.text(14, FontWeight.w500, c.badInk))),
      ]),
    );
  }
}
