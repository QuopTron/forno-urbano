import 'package:flutter/material.dart';
import 'app_state.dart';
import 'theme.dart';

/// Diapositiva 3 de la portada: la historia del negocio, en primera persona.
class PanelHistoria extends StatelessWidget {
  final VoidCallback onVerMenu;
  final VoidCallback onComoPedir;
  const PanelHistoria({
    super.key,
    required this.onVerMenu,
    required this.onComoPedir,
  });

  @override
  Widget build(BuildContext context) {
    final negocio = AppScope.of(context).menu?.negocio;
    final wide = MediaQuery.sizeOf(context).width >= 800;
    final historia = (negocio?.historia.trim().isNotEmpty ?? false)
        ? negocio!.historia
        : 'Nacimos en el barrio con un horno de barro y las ganas de compartir '
            'una pizza como en casa. Cada día amasamos, horneamos y servimos '
            'con las manos y con el corazón.';
    return Column(
      children: [
        const Spacer(),
        const Text(
          'NUESTRA HISTORIA',
          style: TextStyle(
            color: Colors.white60,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.6,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Hecha a mano,\ncomo en casa',
          textAlign: TextAlign.center,
          style: Brand.titulo(wide ? 52 : 36, alto: 1.05, espaciado: -1.0),
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Text(
            historia,
            textAlign: TextAlign.center,
            style: Brand.titulo(
              wide ? 17 : 15,
              peso: FontWeight.w400,
              alto: 1.55,
              color: Colors.white70,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Brand.carbon,
              ),
              onPressed: onVerMenu,
              icon: const Icon(Icons.restaurant_menu_rounded),
              label: const Text('Ver la carta'),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54, width: 1.4),
              ),
              onPressed: onComoPedir,
              icon: const Icon(Icons.help_center_rounded),
              label: const Text('Cómo pedir'),
            ),
          ],
        ),
        const Spacer(),
      ],
    );
  }
}
