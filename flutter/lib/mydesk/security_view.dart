import 'package:flutter/material.dart';
import 'style.dart';

class SecurityView extends StatelessWidget {
  const SecurityView({
    Key? key,
    required this.phoneCode,
    required this.lockAvailable,
    required this.lockOn,
    required this.privateServer,
    required this.onLockChanged,
    required this.onSettings,
  }) : super(key: key);

  final String phoneCode;
  final bool lockAvailable, lockOn, privateServer;
  final ValueChanged<bool> onLockChanged;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    final good = lockAvailable && lockOn;
    return Container(
      color: c.ground,
      child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 28),
          children: [
            Text('Security', style: c.text(28, FontWeight.w600)),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: good ? Dk.banner : c.warnBg,
                  borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                Icon(good ? Icons.verified_user_outlined : Icons.lock_open,
                    size: 36,
                    color: good ? const Color(0xFF8FD9C1) : c.warnInk),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            good
                                ? 'This phone is locked down'
                                : lockAvailable
                                    ? 'App lock is off'
                                    : 'Set a screen lock',
                            style: c.text(18, FontWeight.w600,
                                good ? Colors.white : c.warnInk)),
                        const SizedBox(height: 2),
                        Text(
                            good
                                ? 'MyDesk opens only with your fingerprint or screen lock.'
                                : lockAvailable
                                    ? 'Anyone holding this unlocked phone can open MyDesk.'
                                    : 'Add a PIN or fingerprint in Android settings to protect MyDesk.',
                            style: c.text(15, FontWeight.w400,
                                good ? const Color(0xFFC9DDD6) : c.warnInk)),
                      ]),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            DkCard(
              child: Column(children: [
                DkRow(
                  title: 'App lock',
                  note: 'Fingerprint or screen lock to open MyDesk',
                  trailing: Switch(
                    value: good,
                    activeColor: c.onGreen,
                    activeTrackColor: c.green,
                    onChanged: lockAvailable ? onLockChanged : null,
                  ),
                ),
                DkRow(
                  title: 'Private server',
                  note: privateServer
                      ? 'Your own server is used'
                      : 'Using the RustDesk public server until yours is ready',
                  trailing: Text(privateServer ? 'On' : 'Not yet',
                      style: c.text(15, FontWeight.w600,
                          privateServer ? c.green : c.muted)),
                  last: true,
                ),
              ]),
            ),
            const SizedBox(height: 22),
            Text("This phone's code", style: c.text(17, FontWeight.w600)),
            const SizedBox(height: 10),
            DkCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                        child: SelectableText(phoneCode, style: c.digits(24))),
                    const SizedBox(height: 8),
                    Text(
                        'After you approve this phone, the laptop must show the same code. If it differs, remove that phone.',
                        style: c.text(15, FontWeight.w400, c.muted)),
                  ]),
            ),
            const SizedBox(height: 14),
            DkCard(
              child: DkRow(
                  title: 'All settings',
                  note: 'Display, keyboard, language and more',
                  last: true,
                  onTap: onSettings,
                  trailing: Icon(Icons.chevron_right, color: c.muted)),
            ),
          ]),
    );
  }
}
