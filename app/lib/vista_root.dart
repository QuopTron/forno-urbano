import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'cabecera_root.dart';
import 'root_modelos.dart';
import 'root_fallos.dart';
import 'root_reportes.dart';
import 'root_resumen_modelos.dart';
import 'root_resumen.dart';
import 'root_usuarios.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Vista del administrador de la plataforma (root):
/// resumen, reportes de errores y cuentas.
class VistaRoot extends StatefulWidget {
  const VistaRoot({super.key});

  @override
  State<VistaRoot> createState() => _VistaRootState();
}

class _VistaRootState extends State<VistaRoot> {
  ResumenRoot? _resumen;
  List<ReporteError>? _reportes;
  List<UsuarioRoot>? _usuarios;
  FallosRoot? _fallos;
  String? _error;
  int _seccion = 0; // Resumen | Reportes | Fallos | Usuarios
  String _filtro = '';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      final resumen = await Api.rootResumen(token);
      final reportes = await Api.rootReportes(token, estado: _filtro);
      final usuarios = await Api.rootUsuarios(token);
      final fallos = await Api.rootFallos(token);
      if (!mounted) return;
      setState(() {
        _resumen = resumen;
        _reportes = reportes;
        _usuarios = usuarios;
        _fallos = fallos;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (_resumen == null) _error = e.message;
      });
      if (e.status == 401) await AppScope.read(context).logout();
    }
  }

  Future<void> _filtrar(String filtro) async {
    setState(() => _filtro = filtro);
    await _cargar();
  }

  Future<void> _cambiarUsuario(UsuarioRoot u, bool activo) async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    try {
      await Api.rootCambiarUsuario(token, u.id, activo);
      if (!mounted) return;
      showToast(context, activo ? 'Cuenta activada.' : 'Cuenta desactivada.');
      await _cargar();
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  Widget _contenido() {
    final resumen = _resumen;
    if (resumen == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (var i = 0; i < 4; i++)
              ChoiceChip(
                label: Text(['Resumen', 'Reportes', 'Fallos', 'Usuarios'][i]),
                selected: _seccion == i,
                onSelected: (_) => setState(() => _seccion = i),
              ),
          ],
        ),
        if (_seccion == 0) RootResumen(resumen: resumen),
        if (_seccion == 1)
          RootReportes(
              reportes: _reportes ?? const [],
              filtro: _filtro,
              onFiltro: _filtrar,
              onCambio: _cargar),
        if (_seccion == 2)
          RootFallos(
              fallos: _fallos ??
                  const FallosRoot(pedidos: [], errores: [])),
        if (_seccion == 3)
          RootUsuarios(
              usuarios: _usuarios ?? const [], onCambio: _cambiarUsuario),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.horno,
      body: SafeArea(
        child: Column(
          children: [
            CabeceraRoot(onActualizar: _cargar),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Brand.crema,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: _error != null
                    ? Center(
                        child: ErrorBox(message: _error!, onRetry: _cargar),
                      )
                    : RefreshIndicator(
                        onRefresh: _cargar,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                          child: _contenido(),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
