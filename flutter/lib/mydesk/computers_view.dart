import 'package:flutter/material.dart';
import 'style.dart';

class Computer {
  const Computer({required this.id, required this.name, required this.online});
  final String id, name;
  final bool online;

  String get prettyId {
    if (!RegExp(r'^\d{7,}$').hasMatch(id)) return id;
    final out = StringBuffer();
    for (var i = 0; i < id.length; i++) {
      if (i > 0 && (id.length - i) % 3 == 0) out.write(' ');
      out.write(id[i]);
    }
    return out.toString();
  }
}

enum ComputerAction { connect, files, terminal, wake, rename, remove }

/// The first screen on the phone. It only shows what it is given.
class ComputersView extends StatelessWidget {
  const ComputersView(
      {Key? key,
      required this.computers,
      required this.onAction,
      required this.onAdd})
      : super(key: key);
  final List<Computer> computers;
  final void Function(Computer, ComputerAction) onAction;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = Dk.of(context);
    // The first online computer is the one a person most likely wants.
    final index = computers.indexWhere((e) => e.online);
    final main = computers.isEmpty ? null : computers[index < 0 ? 0 : index];
    final rest = computers.where((e) => e != main).toList();
    return Container(
      color: c.ground,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Row(children: [
            Expanded(
                child: Text('Computers', style: c.text(28, FontWeight.w600))),
            IconButton(
              tooltip: 'Add a computer',
              onPressed: onAdd,
              style: IconButton.styleFrom(
                fixedSize: const Size(48, 48),
                backgroundColor: c.ink,
                foregroundColor: c.ground,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.add),
            ),
          ]),
          const SizedBox(height: 16),
          if (main == null) _empty(c) else _main(c, main),
          if (rest.isNotEmpty) ...[
            const SizedBox(height: 14),
            DkCard(
              child: Column(children: [
                for (final e in rest)
                  DkRow(
                    title: e.name,
                    note: e.online ? 'Online' : 'Offline',
                    last: e == rest.last,
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      e.online
                          ? DkButton('Connect',
                              onPressed: () =>
                                  onAction(e, ComputerAction.connect))
                          : DkButton('Wake',
                              tone: DkTone.warn,
                              onPressed: () =>
                                  onAction(e, ComputerAction.wake)),
                      _more(c, e),
                    ]),
                  ),
              ]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _empty(Dk c) => DkCard(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Add your laptop', style: c.text(20, FontWeight.w600)),
          const SizedBox(height: 8),
          Text(
              'Open MyDesk on the laptop, press Approve a phone, then enter its computer ID here.',
              style: c.text(16, FontWeight.w400, c.muted)),
          const SizedBox(height: 18),
          SizedBox(
              width: double.infinity,
              child:
                  DkButton('Enter computer ID', height: 52, onPressed: onAdd)),
        ]),
      );

  Widget _main(Dk c, Computer e) => DkCard(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                  color: Dk.banner, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.laptop_windows,
                  color: Color(0xFF8FD9C1), size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: c.text(20, FontWeight.w600)),
                    Text(e.prettyId, style: c.digits(14, c.muted)),
                  ]),
            ),
            _more(c, e),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: e.online ? c.green : c.muted)),
            const SizedBox(width: 8),
            Text(
                e.online
                    ? 'Online and ready'
                    : 'Offline. Check that it is on and connected.',
                style:
                    c.text(14, FontWeight.w500, e.online ? c.green : c.muted)),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: e.online
                  ? DkButton('Connect',
                      height: 54,
                      onPressed: () => onAction(e, ComputerAction.connect))
                  : DkButton('Wake',
                      height: 54,
                      tone: DkTone.warn,
                      onPressed: () => onAction(e, ComputerAction.wake)),
            ),
            const SizedBox(width: 10),
            _tool(c, 'Files', Icons.folder_outlined, e, ComputerAction.files),
            const SizedBox(width: 10),
            _tool(c, 'Terminal', Icons.terminal, e, ComputerAction.terminal),
          ]),
        ]),
      );

  Widget _tool(
          Dk c, String label, IconData icon, Computer e, ComputerAction a) =>
      IconButton(
        tooltip: label,
        onPressed: e.online ? () => onAction(e, a) : null,
        style: IconButton.styleFrom(
          fixedSize: const Size(54, 54),
          backgroundColor: c.soft,
          foregroundColor: c.ink,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: Icon(icon),
      );

  Widget _more(Dk c, Computer e) => PopupMenuButton<ComputerAction>(
        tooltip: 'More for ${e.name}',
        icon: Icon(Icons.more_vert, color: c.muted),
        onSelected: (a) => onAction(e, a),
        itemBuilder: (_) => [
          for (final (a, label) in const [
            (ComputerAction.wake, 'Wake'),
            (ComputerAction.rename, 'Rename'),
            (ComputerAction.remove, 'Remove from this phone'),
          ])
            PopupMenuItem(
                value: a, height: 48, child: Text(label, style: c.text(16))),
        ],
      );
}
