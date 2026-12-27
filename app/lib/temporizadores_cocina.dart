import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Temporizador de una pizza en el horno (de una línea del pedido).
class TemporizadorCocina {
  final String clave;
  final String codigo;
  final String pizza;
  final DateTime fin;

  const TemporizadorCocina({
    required this.clave,
    required this.codigo,
    required this.pizza,
    required this.fin,
  });

  /// Segundos que faltan (0 si ya terminó).
  int get restante {
    final s = fin.difference(DateTime.now()).inSeconds;
    return s < 0 ? 0 : s;
  }

  bool get terminado => restante <= 0;
}

/// Varios temporizadores de cocina a la vez, compartidos por la app.
/// Suena una alarma cuando una pizza termina y ordena cuál sale primero.
class CocinaTemporizadores extends ChangeNotifier {
  CocinaTemporizadores._();
  static final CocinaTemporizadores instancia = CocinaTemporizadores._();

  final List<TemporizadorCocina> activos = [];
  final Set<String> alarmas = <String>{};
  final Set<String> listos = <String>{};
  Timer? _reloj;

  /// Clave única por pedido y línea de pizza.
  static String clave(String codigo, int linea) => '$codigo#$linea';

  /// Activos ordenados: primero el que termina antes (sale primero).
  List<TemporizadorCocina> get ordenados {
    final lista = [...activos]..sort((a, b) => a.fin.compareTo(b.fin));
    return lista;
  }

  /// Busca el temporizador activo de una línea del pedido.
  TemporizadorCocina? deLinea(String clave) {
    for (final t in activos) {
      if (t.clave == clave) return t;
    }
    return null;
  }

  /// Mete una pizza al horno durante [minutos]; avisa cuando termina.
  void iniciar({
    required String codigo,
    required String pizza,
    required int linea,
    required int minutos,
  }) {
    final k = clave(codigo, linea);
    activos.removeWhere((t) => t.clave == k);
    listos.remove(k);
    alarmas.remove(k);
    activos.add(TemporizadorCocina(
      clave: k,
      codigo: codigo,
      pizza: pizza,
      fin: DateTime.now().add(Duration(minutes: minutos)),
    ));
    _arrancarReloj();
    notifyListeners();
  }

  /// Saca la pizza del horno: quita su temporizador y la marca lista.
  void sacar(String k) {
    activos.removeWhere((t) => t.clave == k);
    alarmas.remove(k);
    listos.add(k);
    _pararSiVacio();
    notifyListeners();
  }

  /// Quita el aviso de alarma sin tocar el estado de la pizza.
  void silenciar(String k) {
    alarmas.remove(k);
    notifyListeners();
  }

  bool tieneListo(String k) => listos.contains(k);

  void _arrancarReloj() {
    _reloj ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    var suena = false;
    for (final t in activos) {
      if (t.terminado && !alarmas.contains(t.clave)) {
        alarmas.add(t.clave);
        suena = true;
      }
    }
    if (suena) _sonarAlarma();
    // Si todas las pizzas ya salieron, el reloj se detiene hasta la próxima.
    if (activos.every((t) => t.terminado)) _pararSiVacio();
    notifyListeners();
  }

  void _pararSiVacio() {
    if (activos.isNotEmpty && activos.any((t) => !t.terminado)) return;
    _reloj?.cancel();
    _reloj = null;
  }

  void _sonarAlarma() {
    // Aviso sonoro y vibración; si el dispositivo no lo permite, no falla.
    try {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.vibrate();
    } catch (_) {}
  }
}
