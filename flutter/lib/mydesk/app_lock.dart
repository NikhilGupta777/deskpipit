import 'package:flutter/material.dart';
import 'style.dart';

/// Covers the whole app until the phone's owner proves who they are.
///
/// The lock closes at start and whenever the app was away for longer than [grace].
/// Anything other than a clear yes from [authenticate] keeps it closed.
class AppLock extends StatefulWidget {
  const AppLock({
    Key? key,
    required this.child,
    required this.enabled,
    required this.authenticate,
    this.grace = const Duration(seconds: 30),
    this.clock = DateTime.now,
  }) : super(key: key);
  final Widget child;
  final Future<bool> Function() enabled;
  final Future<bool> Function() authenticate;
  final Duration grace;
  final DateTime Function() clock;

  @override
  State<AppLock> createState() => _AppLockState();
}

class _AppLockState extends State<AppLock> with WidgetsBindingObserver {
  bool _locked = true;
  bool _asking = false;
  DateTime? _left;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _unlock();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system's own unlock screen also puts the app in the background.
    if (_asking) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _left ??= widget.clock();
    } else if (state == AppLifecycleState.resumed) {
      final left = _left;
      _left = null;
      if (left != null) {
        final away = widget.clock().difference(left);
        // A negative time means the clock was changed.
        if (away >= widget.grace || away.isNegative)
          setState(() => _locked = true);
      }
      if (_locked) _unlock();
    }
  }

  Future<void> _unlock() async {
    if (_asking) return;
    _asking = true;
    var ok = false;
    try {
      ok = !await widget.enabled() || await widget.authenticate();
    } catch (e) {
      debugPrint('App lock: $e');
    }
    _asking = false;
    _left = null;
    if (mounted && ok) setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    return Stack(textDirection: TextDirection.ltr, children: [
      // Kept alive so a session survives, but it gets no touches, keys or screen reader.
      ExcludeSemantics(
        excluding: _locked,
        child: ExcludeFocus(
            excluding: _locked,
            child: AbsorbPointer(absorbing: _locked, child: widget.child)),
      ),
      if (_locked)
        Positioned.fill(
          child: Material(
            color: c.ground,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Spacer(),
                      Icon(Icons.fingerprint, size: 56, color: c.green),
                      const SizedBox(height: 20),
                      Text('MyDesk is locked',
                          style: c.text(28, FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text(
                          'Use your fingerprint or screen lock to reach your computers.',
                          style: c.text(16, FontWeight.w400, c.muted)),
                      const Spacer(flex: 2),
                      SizedBox(
                          width: double.infinity,
                          child: DkButton('Unlock',
                              height: 54, onPressed: _unlock)),
                    ]),
              ),
            ),
          ),
        ),
    ]);
  }
}
