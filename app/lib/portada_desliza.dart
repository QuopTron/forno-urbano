import 'package:flutter/material.dart';

/// "Desliza": flecha que rebota suavemente para invitar a bajar.
class DeslizaHint extends StatefulWidget {
  final VoidCallback onTap;
  const DeslizaHint({super.key, required this.onTap});

  @override
  State<DeslizaHint> createState() => _DeslizaHintState();
}

class _DeslizaHintState extends State<DeslizaHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Desliza para ver el menú',
              style: TextStyle(
                color: Colors.white60,
                fontSize: 11.5,
                letterSpacing: 0.6,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, child) => Transform.translate(
                offset: Offset(0, 4 * Curves.easeInOut.transform(_ctrl.value)),
                child: child,
              ),
              child: const Icon(Icons.keyboard_arrow_down_rounded,
                  color: Colors.white, size: 26),
            ),
          ],
        ),
      ),
    );
  }
}
