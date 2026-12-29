import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models.dart';
import 'seccion_negocio_partes.dart';
import 'sedes_publicas.dart';
import 'theme.dart';
import 'utils.dart';

/// Sección pública del negocio: historia, misión, visión y contacto.
/// La ve quien todavía no inició sesión, antes del menú.
/// Sin tarjetas ni recuadros: solo líneas finas y tipografía.
class SeccionNegocio extends StatelessWidget {
  final Negocio negocio;
  const SeccionNegocio({super.key, required this.negocio});

  @override
  Widget build(BuildContext context) {
    final n = negocio;
    final dosColumnas = MediaQuery.sizeOf(context).width >= 760;
    final mision = BloqueNegocio(etiqueta: 'MISIÓN', texto: n.mision);
    final vision = BloqueNegocio(etiqueta: 'VISIÓN', texto: n.vision);
    final tiktok = n.tiktok.replaceFirst('@', '');
    return ColoredBox(
      color: Brand.crema,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 46, 20, 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const EncabezadoNegocio(),
                if (n.historia.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Text(n.historia,
                        style: Brand.titulo(
                          19,
                          color: Brand.texto,
                          peso: FontWeight.w400,
                          alto: 1.55,
                        )),
                  ),
                ],
                const SizedBox(height: 26),
                if (dosColumnas)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: mision),
                      const SizedBox(width: 36),
                      Expanded(child: vision),
                    ],
                  )
                else ...[
                  mision,
                  const SizedBox(height: 22),
                  vision,
                ],
                const SizedBox(height: 30),
                Container(height: 1, color: Brand.borde),
                const SizedBox(height: 18),
                const Text('ENCUÉNTRANOS', style: etiquetaNegocio),
                const SizedBox(height: 12),
                if (n.direccion.isNotEmpty)
                  DatoNegocio(
                    icono: Icons.location_on_rounded,
                    texto: n.direccion,
                    onTap: () => openMapa(n.direccion),
                  ),
                if (n.horario.isNotEmpty)
                  DatoNegocio(icono: Icons.schedule_rounded, texto: n.horario),
                if (n.whatsappVisible.isNotEmpty)
                  DatoNegocio(
                    icono: Icons.chat_rounded,
                    texto: 'WhatsApp ${whatsappBonito(n.whatsappVisible)}',
                    onTap: () => openWhatsapp(
                        n.whatsapp, 'Hola Forno Urbano, quiero hacer un pedido.'),
                  ),
                DatoNegocio(
                  icono: Icons.facebook_rounded,
                  texto: 'Facebook Forno Urbano',
                  onTap: openFacebook,
                ),
                if (n.correo.isNotEmpty)
                  DatoNegocio(
                    icono: Icons.alternate_email_rounded,
                    texto: n.correo,
                    onTap: () => launchUrl(Uri.parse('mailto:${n.correo}')),
                  ),
                if (tiktok.isNotEmpty)
                  DatoNegocio(
                    icono: Icons.music_note_rounded,
                    texto: 'TikTok ${n.tiktok}',
                    onTap: () => launchUrl(
                      Uri.parse('https://www.tiktok.com/@$tiktok'),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                const SedesPublicas(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
