import 'package:flutter/material.dart';
import 'motion.dart';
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
  bool _refused = false;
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
    if (mounted) {
      setState(() {
        _locked = !ok;
        _refused = !ok;
      });
    }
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
      // Closing is instant, so nothing can be seen; only opening fades.
      Positioned.fill(
        child: IgnorePointer(
          ignoring: !_locked,
          child: AnimatedSwitcher(
            duration: Duration.zero,
            reverseDuration: dkTime(context, 220),
            child: _locked ? _cover(c) : const SizedBox.expand(),
          ),
        ),
      ),
    ]);
  }

  Widget _cover(Dk c) => Material(
        key: const ValueKey('locked'),
        color: c.ground,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DkAppear(
                            child: Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                  color: Dk.banner,
                                  borderRadius: BorderRadius.circular(24)),
                              child: const Icon(Icons.fingerprint,
                                  size: 48, color: Color(0xFF8FD9C1)),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text('DeskPipit is locked',
                              style: c.text(28, FontWeight.w600)),
                          const SizedBox(height: 8),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                                _refused
                                    ? 'Set a screen lock in Android settings if needed, then tap Unlock and confirm your identity.'
                                    : 'Use your fingerprint or screen lock to reach your computers.',
                                style: c.text(16, FontWeight.w400, c.muted)),
                          ),
                        ]),
                  ),
                ),
              ),
              SizedBox(
                  width: double.infinity,
                  child: DkButton('Unlock', height: 54, onPressed: _unlock)),
            ]),
          ),
        ),
      );
}
