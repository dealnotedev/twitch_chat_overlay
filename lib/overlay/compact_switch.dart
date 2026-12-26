import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// A settings label and an independently clickable switch.
class SettingSwitchRow extends StatelessWidget {
  const SettingSwitchRow({
    required this.switchKey,
    required this.label,
    required this.value,
    required this.onChanged,
    this.showLock = false,
    super.key,
  });

  final Key switchKey;
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool showLock;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: ExcludeSemantics(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.white),
            ),
          ),
        ),
        if (showLock)
          const Icon(Icons.lock_outline, size: 14, color: Color(0xFFAAA2B6)),
        CompactSwitch(
          key: switchKey,
          label: label,
          value: value,
          onChanged: onChanged,
        ),
      ],
    ),
  );
}

class CompactSwitch extends StatefulWidget {
  const CompactSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  State<CompactSwitch> createState() => _CompactSwitchState();
}

const _size = Size(36, 20);
const _travel = 16.0;

class _CompactSwitchState extends State<CompactSwitch>
    with TickerProviderStateMixin, ToggleableStateMixin<CompactSwitch> {
  @override
  bool get value => widget.value;

  @override
  bool get tristate => false;

  @override
  ValueChanged<bool?>? get onChanged =>
      widget.onChanged == null ? null : (next) => widget.onChanged!(next!);

  @override
  void initState() {
    super.initState();
    positionController.duration = const Duration(milliseconds: 120);
    position
      ..curve = Curves.easeInOut
      ..reverseCurve = null;
  }

  @override
  void didUpdateWidget(CompactSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (value != oldWidget.value || !isInteractive) animateToValue();
  }

  void _drag(DragUpdateDetails details) {
    positionController.value += details.delta.dx / _travel;
  }

  void _endDrag(DragEndDetails details) {
    final next = position.value >= 0.5;
    if (next != value) widget.onChanged?.call(next);
    // A platform setting can remain unchanged while its request is pending.
    animateToValue();
  }

  @override
  Widget build(BuildContext context) {
    final current = states;
    return Semantics(
      label: widget.label,
      toggled: value,
      child: GestureDetector(
        excludeFromSemantics: true,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragUpdate: isInteractive ? _drag : null,
        onHorizontalDragEnd: isInteractive ? _endDrag : null,
        onHorizontalDragCancel: isInteractive ? animateToValue : null,
        child: Opacity(
          opacity: isInteractive ? 1 : .4,
          child: buildToggleable(
            mouseCursor: WidgetStateMouseCursor.clickable,
            size: _size,
            painter: _SwitchPainter(
              position,
              hovered: current.contains(WidgetState.hovered),
              focused: current.contains(WidgetState.focused),
              pressed: downPosition != null,
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchPainter extends CustomPainter {
  _SwitchPainter(
    this.position, {
    required this.hovered,
    required this.focused,
    required this.pressed,
  }) : super(repaint: position);

  final Animation<double> position;
  final bool hovered;
  final bool focused;
  final bool pressed;

  @override
  void paint(Canvas canvas, Size size) {
    const lilac = Color(0xFFBF94FF);
    final t = position.value;
    final track = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(5),
    );
    final background = pressed
        ? const Color(0xFF472675)
        : hovered || focused
        ? const Color(0xFF30213F)
        : Color.lerp(const Color(0xFF1F1F23), const Color(0xFF372750), t)!;
    canvas.drawRRect(track, Paint()..color = background);
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = focused ? 2 : 1
      ..color = hovered || focused
          ? lilac
          : Color.lerp(const Color(0xFF756C84), const Color(0xFF9146FF), t)!;
    canvas.drawRRect(track.deflate(border.strokeWidth / 2), border);

    // Reveal the check only once the thumb has cleared the left slot.
    if (t > .75) {
      canvas.drawPath(
        Path()
          ..moveTo(5.5, 10)
          ..lineTo(8.5, 13)
          ..lineTo(14, 7.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = lilac.withValues(alpha: (t - .75) * 4),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(3 + _travel * t, 3, 14, 14),
        const Radius.circular(3),
      ),
      Paint()..color = Color.lerp(const Color(0xFFBDB5CB), lilac, t)!,
    );
  }

  @override
  bool shouldRepaint(_SwitchPainter oldDelegate) =>
      position != oldDelegate.position ||
      hovered != oldDelegate.hovered ||
      focused != oldDelegate.focused ||
      pressed != oldDelegate.pressed;
}
