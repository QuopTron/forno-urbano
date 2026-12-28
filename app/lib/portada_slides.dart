import 'dart:async';
import 'package:flutter/material.dart';
import 'horno_view.dart';
import 'portada_historia.dart';
import 'portada_paneles.dart';
import 'portada_pizza.dart';
import 'theme.dart';

/// Portada de inicio: tres diapositivas que rotan solas (marca, pizza del día
/// e historia). Se pausan al pasar el mouse, se cambian con los puntos o con
/// un deslizamiento lateral.
class PortadaSlides extends StatefulWidget {
  final VoidCallback onVerMenu;
  final VoidCallback onComoPedir;
  final VoidCallback onCuenta;
  const PortadaSlides({
    super.key,
    required this.onVerMenu,
    required this.onComoPedir,
    required this.onCuenta,
  });

  @override
  State<PortadaSlides> createState() => _PortadaSlidesState();
}

class _PortadaSlidesState extends State<PortadaSlides> {
  static const _total = 3;
  static const _cada = Duration(seconds: 7);
  Timer? _reloj;
  int _i = 0;
  bool _pausa = false;

  @override
  void initState() {
    super.initState();
    _reloj = Timer.periodic(_cada, (_) {
      if (!_pausa && mounted) setState(() => _i = (_i + 1) % _total);
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  void _ir(int i) => setState(() => _i = (i + _total) % _total);

  Widget _panel() => switch (_i) {
        0 => PanelMarca(
            onVerMenu: widget.onVerMenu,
            onComoPedir: widget.onComoPedir,
            onCuenta: widget.onCuenta,
          ),
        1 => PanelPizza(onVerMenu: widget.onVerMenu),
        _ => PanelHistoria(
            onVerMenu: widget.onVerMenu,
            onComoPedir: widget.onComoPedir,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final pantalla = MediaQuery.sizeOf(context);
    final wide = pantalla.width >= 800;
    final alto = (pantalla.height * (wide ? 0.86 : 0.84)).clamp(540.0, 780.0);
    return SizedBox(
      height: alto,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: horno3dDisponible
                  ? construirHorno()
                  : Image.asset(
                      'assets/horno.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: Brand.horno),
                    ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x99000000),
                      Color(0x1A000000),
                      Color(0x99111111),
                      Brand.horno,
                    ],
                    stops: [0.0, 0.4, 0.86, 1.0],
                  ),
                ),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -120) _ir(_i + 1);
                if (v > 120) _ir(_i - 1);
              },
              child: MouseRegion(
                onEnter: (_) => _pausa = true,
                onExit: (_) => _pausa = false,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 74, 20, 42),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 520),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      layoutBuilder: (actual, prev) => Stack(
                        fit: StackFit.expand,
                        children: [...prev, if (actual != null) actual],
                      ),
                      transitionBuilder: (hijo, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.05),
                            end: Offset.zero,
                          ).animate(anim),
                          child: hijo,
                        ),
                      ),
                      child: KeyedSubtree(key: ValueKey(_i), child: _panel()),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 10,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < _total; i++)
                      GestureDetector(
                        onTap: () => _ir(i),
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _i ? 26 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: i == _i ? Colors.white : Colors.white30,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
