import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'motion.dart';
import 'style.dart';

class SessionTool {
  const SessionTool(this.label, this.icon, this.onPressed,
      {this.active = false});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool active;
}

/// The bar under the computer's screen. Always dark, so it stays apart from the picture.
class SessionBar extends StatelessWidget {
  const SessionBar(
      {Key? key,
      required this.tools,
      required this.keys,
      required this.onHide,
      required this.onClose})
      : super(key: key);
  final List<SessionTool> tools;
  final Map<String, VoidCallback> keys;
  final VoidCallback? onHide;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    const c = Dk.dark;
    return MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Material(
          color: c.ground,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(children: [
                        for (final e in keys.entries)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: TextButton(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                e.value();
                              },
                              style: TextButton.styleFrom(
                                minimumSize: const Size(50, 44),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                backgroundColor: c.card,
                                foregroundColor: c.ink,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                                textStyle: c.text(15, FontWeight.w500),
                              ),
                              child: Text(e.key),
                            ),
                          ),
                      ]),
                    ),
                  ),
                  IconButton(
                      tooltip: 'Hide bar',
                      color: c.ink,
                      onPressed: onHide,
                      icon: const Icon(Icons.expand_more)),
                  IconButton(
                    tooltip: 'Disconnect',
                    onPressed: onClose,
                    style: IconButton.styleFrom(
                        fixedSize: const Size(44, 44),
                        backgroundColor: const Color(0xFFF2B8A8),
                        foregroundColor: const Color(0xFF4A1206),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10))),
                    icon: const Icon(Icons.close),
                  ),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  for (final t in tools) ...[
                    if (t != tools.first) const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: t.active,
                        child: DkPress(
                            child: Material(
                          color: t.active ? c.green : c.card,
                          animationDuration: dkTime(context, 180),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: t.onPressed,
                            child: SizedBox(
                              height: 58,
                              child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(t.icon,
                                        size: 22,
                                        color: t.active ? c.onGreen : c.ink),
                                    const SizedBox(height: 2),
                                    Text(t.label,
                                        maxLines: 1,
                                        style: c.text(13, FontWeight.w500,
                                            t.active ? c.onGreen : c.ink)),
                                  ]),
                            ),
                          ),
                        )),
                      ),
                    ),
                  ],
                ]),
              ]),
            ),
          ),
        ));
  }
}
