import 'dart:async';

import 'package:flutter/material.dart';
import 'code_cells.dart';
import 'motion.dart';
import 'style.dart';

/// Where a connection stands. The same three steps show from the first tap to the picture.
class ConnectSteps extends StatelessWidget {
  const ConnectSteps(this.step, {Key? key}) : super(key: key);
  final int step;
  static const labels = ['Connect', 'Sign in', 'Show screen'];

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    return Semantics(
      label: 'Step ${step + 1} of 3, ${labels[step]}',
      excludeSemantics: true,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: i < step ? 1 : 0),
                  duration: dkTime(context, 320),
                  curve: Curves.easeOutCubic,
                  builder: (_, t, __) => i == step
                      ? LinearProgressIndicator(
                          minHeight: 6,
                          color: c.green,
                          backgroundColor: c.soft,
                          value:
                              dkTime(context, 1) == Duration.zero ? 0.5 : null)
                      : LinearProgressIndicator(
                          minHeight: 6,
                          color: c.green,
                          backgroundColor: c.soft,
                          value: t),
                ),
              ),
              const SizedBox(height: 6),
              Text(labels[i],
                  style: c.text(
                      13,
                      i == step ? FontWeight.w600 : FontWeight.w400,
                      i <= step ? c.ink : c.muted)),
            ]),
          ),
        ],
      ]),
    );
  }
}

/// Shown while the phone reaches the computer and while the first picture loads.
class ConnectProgress extends StatefulWidget {
  const ConnectProgress(
      {Key? key, required this.step, this.title, required this.onCancel})
      : super(key: key);
  final int step;
  final String? title;
  final VoidCallback? onCancel;

  @override
  State<ConnectProgress> createState() => _ConnectProgressState();
}

class _ConnectProgressState extends State<ConnectProgress> {
  Timer? _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 8), () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static const _text = [
    ('Reaching the computer', 'Checking that it is really yours.'),
    ('Signing in', 'Proving that this phone is approved.'),
    ('Signed in', 'Loading the screen.'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    final (title, note) = _text[widget.step];
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConnectSteps(widget.step),
          const SizedBox(height: 22),
          Semantics(
              liveRegion: true,
              child: Text(widget.title ?? title,
                  style: c.text(20, FontWeight.w600))),
          const SizedBox(height: 4),
          DkSize(
            alignment: Alignment.topLeft,
            child: Text(
                _slow
                    ? 'This is taking longer than usual. Check that the computer is on and connected to the internet.'
                    : note,
                style: c.text(15, FontWeight.w400, c.muted)),
          ),
          if (widget.onCancel != null) ...[
            const SizedBox(height: 22),
            DkButton('Cancel',
                tone: DkTone.soft, height: 50, onPressed: widget.onCancel),
          ],
        ]);
  }
}

/// What went wrong and what the person can do about it.
class Problem {
  const Problem(this.title, this.advice, this.icon, {this.retry = true});
  final String title, advice;
  final IconData icon;
  final bool retry;

  static Problem of(String error) {
    final e = error.toLowerCase();
    bool has(String s) => e.contains(s);
    if (has('not approved')) {
      return const Problem(
          'This phone is not approved yet',
          'On the computer, open DeskPipit and press Approve a phone. Then try again here within 5 minutes.',
          Icons.phonelink_lock);
    }
    if (has('too many wrong') || has('please try')) {
      return const Problem(
          'Locked for 15 minutes',
          'There were too many wrong passwords or codes. If that was not you, open DeskPipit on the computer and press Remove beside this phone.',
          Icons.lock_clock,
          retry: false);
    }
    if (has('google authenticator')) {
      return const Problem(
          'The computer is not set up yet',
          'On the computer, open DeskPipit and turn on Google Authenticator. Phones can connect after that.',
          Icons.pin_outlined);
    }
    if (has('verified as secure') || has('key mismatch')) {
      return const Problem(
          'Stopped to keep you safe',
          'The computer could not prove that it is yours, so nothing was sent. Try another network. If this keeps happening, do not sign in.',
          Icons.gpp_maybe_outlined);
    }
    if (has('offline')) {
      return const Problem(
          'The computer is offline',
          'Check that it is on, awake and connected to the internet.',
          Icons.cloud_off_outlined);
    }
    if (has('id does not exist')) {
      return const Problem(
          'No computer has this ID',
          'Compare it with the Computer ID that DeskPipit shows on the computer.',
          Icons.search_off,
          retry: false);
    }
    if (has('manually by the peer')) {
      return const Problem(
          'The computer ended the session',
          'Someone at the computer pressed Disconnect, or this phone was removed there.',
          Icons.link_off);
    }
    if (has('inactiv')) {
      return const Problem(
          'Signed out after a long pause',
          'Nothing was touched for 30 minutes, so the session was closed.',
          Icons.timer_off_outlined);
    }
    if (has('timeout') ||
        has('reset by') ||
        has('failed to') ||
        has('closed')) {
      return const Problem(
          'The connection dropped',
          'Check the internet on this phone and on the computer.',
          Icons.wifi_off);
    }
    return Problem('Could not connect', error, Icons.error_outline);
  }
}

class ConnectProblem extends StatefulWidget {
  const ConnectProblem(
      {Key? key,
      required this.error,
      required this.onClose,
      this.onRetry,
      this.retryIn})
      : super(key: key);
  final String error;
  final VoidCallback onClose;
  final VoidCallback? onRetry;

  /// Seconds until it tries again by itself.
  final int? retryIn;

  @override
  State<ConnectProblem> createState() => _ConnectProblemState();
}

class _ConnectProblemState extends State<ConnectProblem> {
  late int? _left = widget.retryIn;
  Timer? _timer;
  bool _used = false;

  @override
  void initState() {
    super.initState();
    if (_left != null && widget.onRetry != null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _left = _left! - 1);
        if (_left! <= 0) _retry();
      });
    }
  }

  void _retry() {
    _timer?.cancel();
    if (_used) return;
    _used = true;
    widget.onRetry!();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    final p = Problem.of(widget.error);
    final left = _left;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                    color: c.badBg, borderRadius: BorderRadius.circular(14)),
                child: Icon(p.icon, color: c.badInk, size: 28),
              )),
          const SizedBox(height: 16),
          Semantics(
              liveRegion: true,
              child: Text(p.title, style: c.text(20, FontWeight.w600))),
          const SizedBox(height: 6),
          Text(p.advice, style: c.text(16, FontWeight.w400, c.muted)),
          const SizedBox(height: 22),
          if (p.retry && widget.onRetry != null) ...[
            DkButton(
                left == null || left <= 0 ? 'Try again' : 'Try again ($left)',
                height: 50,
                onPressed: _retry),
            const SizedBox(height: 10),
          ],
          DkButton('Close',
              tone: DkTone.soft, height: 50, onPressed: widget.onClose),
        ]);
  }
}

/// The computer's password. [wrong] says that the last one was refused.
class PasswordCard extends StatefulWidget {
  const PasswordCard(
      {Key? key,
      required this.controller,
      required this.remember,
      required this.onRemember,
      required this.onSubmit,
      required this.onCancel,
      this.wrong = false})
      : super(key: key);
  final TextEditingController controller;
  final bool remember, wrong;
  final ValueChanged<bool> onRemember;
  final VoidCallback onSubmit, onCancel;

  @override
  State<PasswordCard> createState() => _PasswordCardState();
}

class _PasswordCardState extends State<PasswordCard> {
  bool _show = false;
  late bool _remember = widget.remember;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    final ready = widget.controller.text.trim().isNotEmpty;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ConnectSteps(1),
          const SizedBox(height: 22),
          Text('Computer password', style: c.text(20, FontWeight.w600)),
          const SizedBox(height: 4),
          Text('The one you chose in DeskPipit on the computer.',
              style: c.text(15, FontWeight.w400, c.muted)),
          const SizedBox(height: 20),
          TextField(
            controller: widget.controller,
            autofocus: true,
            obscureText: !_show,
            enableSuggestions: false,
            autocorrect: false,
            style: c.text(18),
            decoration: dkField(c, 'Password',
                error: widget.wrong && !ready
                    ? 'That password was not right. Try again.'
                    : null,
                suffix: IconButton(
                    tooltip: _show ? 'Hide password' : 'Show password',
                    onPressed: () => setState(() => _show = !_show),
                    icon: Icon(
                        _show
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: c.muted))),
            onSubmitted: (_) => ready ? widget.onSubmit() : null,
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: c.green,
            checkColor: c.onGreen,
            title: Text('Remember on this phone', style: c.text(15)),
            value: _remember,
            onChanged: (v) {
              setState(() => _remember = v ?? false);
              widget.onRemember(_remember);
            },
          ),
          const SizedBox(height: 8),
          DkButton('Continue',
              height: 50, onPressed: ready ? widget.onSubmit : null),
          const SizedBox(height: 10),
          DkButton('Cancel',
              tone: DkTone.soft, height: 50, onPressed: widget.onCancel),
        ]);
  }
}

class CodeCard extends StatelessWidget {
  const CodeCard(
      {Key? key,
      required this.controller,
      required this.onDone,
      required this.onCancel,
      this.wrong = false})
      : super(key: key);
  final TextEditingController controller;
  final VoidCallback onDone, onCancel;
  final bool wrong;

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ConnectSteps(1),
          const SizedBox(height: 22),
          Text('Google Authenticator code', style: c.text(20, FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Open Google Authenticator and type the 6 digits for the MyDesk entry.',
              style: c.text(15, FontWeight.w400, c.muted)),
          const SizedBox(height: 16),
          CodeCells(controller: controller, onDone: onDone, wrong: wrong),
          if (wrong)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Semantics(
                  liveRegion: true,
                  child: Text(
                      'That code did not work. Each code works once, so wait for the next one.',
                      style: c.text(15, FontWeight.w500, c.badText))),
            ),
          const SizedBox(height: 20),
          DkButton('Cancel',
              tone: DkTone.soft, height: 50, onPressed: onCancel),
        ]);
  }
}
