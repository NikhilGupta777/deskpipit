import 'package:flutter/material.dart';
import 'motion.dart';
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
            Semantics(
                header: true,
                child: Text('Security', style: c.text(28, FontWeight.w600))),
            const SizedBox(height: 18),
            DkAppear(child: _status(context, c, good)),
            const SizedBox(height: 14),
            DkAppear(
              order: 1,
              child: DkCard(
                child: Column(children: [
                  MergeSemantics(
                    child: DkRow(
                      title: 'App lock',
                      note: 'Fingerprint or screen lock to open DeskPipit',
                      trailing: Switch(
                        value: good,
                        activeColor: c.onGreen,
                        activeTrackColor: c.green,
                        onChanged: lockAvailable ? onLockChanged : null,
                      ),
                    ),
                  ),
                  DkRow(
                      title: 'Google Authenticator',
                      note: 'A new code at every sign-in',
                      trailing: _state(c, 'Always', true)),
                  DkRow(
                      title: 'Hidden from screenshots',
                      note: 'Android screenshot protection is enabled',
                      trailing: _state(c, 'Always', true)),
                  DkRow(
                    title: 'Private server',
                    note: privateServer
                        ? 'Your own server is used'
                        : 'Public test server. Sign in under All settings → Account → Login.',
                    trailing: _state(
                        c, privateServer ? 'On' : 'Not yet', privateServer),
                    last: true,
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 22),
            Text("This phone's code", style: c.text(17, FontWeight.w600)),
            const SizedBox(height: 10),
            DkAppear(
              order: 2,
              child: DkCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                          child:
                              SelectableText(phoneCode, style: c.digits(24))),
                      const SizedBox(height: 8),
                      Text(
                          'After you approve this phone, the computer must show the same code. If it differs, press Remove there.',
                          style: c.text(15, FontWeight.w400, c.muted)),
                    ]),
              ),
            ),
            const SizedBox(height: 14),
            DkAppear(
              order: 3,
              child: DkCard(
                padding: EdgeInsets.zero,
                child: Theme(
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                    childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                    expandedAlignment: Alignment.centerLeft,
                    iconColor: c.muted,
                    collapsedIconColor: c.muted,
                    title: Text('If you lose this phone',
                        style: c.text(16, FontWeight.w500)),
                    children: [
                      Text(
                          'Go to the computer and open DeskPipit. Press Remove beside this phone, or Block all. Check that the session ends. Keep pairing closed. Then change the password there.',
                          style: c.text(15, FontWeight.w400, c.muted)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            DkAppear(
              order: 4,
              child: DkCard(
                child: DkRow(
                    title: 'All settings',
                    note: 'Display, keyboard, language and more',
                    last: true,
                    onTap: onSettings,
                    trailing: Icon(Icons.chevron_right, color: c.muted)),
              ),
            ),
          ]),
    );
  }

  Widget _state(Dk c, String text, bool on) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        if (on)
          Padding(
              padding: const EdgeInsets.only(right: 5),
              child: Icon(Icons.check_circle, size: 18, color: c.green)),
        Text(text, style: c.text(15, FontWeight.w600, on ? c.green : c.muted)),
      ]);

  Widget _status(BuildContext context, Dk c, bool good) {
    final (title, note) = good
        ? (
            'This phone is locked down',
            'DeskPipit opens only with your fingerprint or screen lock.'
          )
        : lockAvailable
            ? (
                'App lock is off',
                'Anyone holding this unlocked phone can open DeskPipit.'
              )
            : (
                'Set a screen lock',
                'Add a PIN or fingerprint in Android settings to protect DeskPipit.'
              );
    return AnimatedContainer(
      duration: dkTime(context, 300),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: good ? Dk.banner : c.warnBg,
          borderRadius: BorderRadius.circular(20)),
      child: Row(children: [
        AnimatedSwitcher(
          duration: dkTime(context, 300),
          transitionBuilder: (child, a) =>
              ScaleTransition(scale: a, child: child),
          child: Icon(good ? Icons.verified_user_outlined : Icons.lock_open,
              key: ValueKey(good),
              size: 36,
              color: good ? const Color(0xFF8FD9C1) : c.warnInk),
        ),
        const SizedBox(width: 16),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: c.text(
                    18, FontWeight.w600, good ? Colors.white : c.warnInk)),
            const SizedBox(height: 2),
            Text(note,
                style: c.text(15, FontWeight.w400,
                    good ? const Color(0xFFC9DDD6) : c.warnInk)),
          ]),
        ),
      ]),
    );
  }
}
