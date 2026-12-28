import 'package:flutter/material.dart';
import 'app_state.dart';
import 'portada_desliza.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Diapositiva 1 de la portada: la marca, el saludo y los accesos principales.
class PanelMarca extends StatelessWidget {
  final VoidCallback onVerMenu;
  final VoidCallback onComoPedir;
  final VoidCallback onCuenta;
  const PanelMarca({
    super.key,
    required this.onVerMenu,
    required this.onComoPedir,
    required this.onCuenta,
  });

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final abierto = isOpenNow();
    final wide = MediaQuery.sizeOf(context).width >= 800;
    return Column(
      children: [
        const Spacer(),
        BrandLogo(size: wide ? 96 : 80),
        const SizedBox(height: 14),
        Text(
          'PIZZERÍA ARTESANAL · 40 CM',
          style: TextStyle(
            fontSize: wide ? 12 : 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: wide ? 2.8 : 2.0,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Forno Urbano',
            style: Brand.titulo(
              wide ? 76 : 52,
              alto: 1.0,
              espaciado: wide ? -1.6 : -1.0,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 34, height: 1, color: Colors.white24),
            const SizedBox(width: 8),
            const Icon(Icons.local_fire_department_rounded,
                size: 16, color: Colors.white54),
            const SizedBox(width: 8),
            Container(width: 34, height: 1, color: Colors.white24),
          ],
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(
            'Masa artesanal, ingredientes frescos y el sabor de siempre.\n'
            'Delivery por motito o recojo en el local.',
            textAlign: TextAlign.center,
            style: Brand.titulo(
              wide ? 17 : 15,
              peso: FontWeight.w400,
              estilo: FontStyle.italic,
              alto: 1.5,
              color: Colors.white70,
            ),
          ),
        ),
        const SizedBox(height: 20),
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
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              label: const Text('Ver el menú'),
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
            // En celular la sesión está en la barra superior; así los dos
            // botones principales no se separan.
            if (wide)
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: onCuenta,
                icon: Icon(
                  estado.isLogged
                      ? Icons.account_circle_rounded
                      : Icons.login_rounded,
                  size: 18,
                ),
                label: Text(estado.isLogged ? 'Mi cuenta' : 'Iniciar sesión'),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 8,
          children: [
            if (estado.isLogged)
              _Chip(
                icon: Icons.person_rounded,
                label: 'Hola, ${estado.user?.nombre ?? ''}',
              ),
            _Chip(
              icon: abierto
                  ? Icons.storefront_rounded
                  : Icons.nights_stay_rounded,
              label: abierto ? 'Abierto ahora' : 'Cerrado ahora',
            ),
            const _Chip(
                icon: Icons.delivery_dining_rounded,
                label: 'Delivery y recojo'),
            const _Chip(icon: Icons.qr_code_2_rounded, label: 'Pago con QR'),
          ],
        ),
        const Spacer(),
        DeslizaHint(onTap: onVerMenu),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Chip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white70),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
