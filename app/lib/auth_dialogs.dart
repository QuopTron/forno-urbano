import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api.dart';
import 'app_state.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

// ============================================================
// INICIAR SESIÓN / CREAR CUENTA (cliente)
// ============================================================
class AuthDialog extends StatefulWidget {
  final bool iniciarEnRegistro;
  const AuthDialog({super.key, this.iniciarEnRegistro = false});

  @override
  State<AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends State<AuthDialog> {
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _usuario = TextEditingController();
  final _pass = TextEditingController();
  late bool _registro;
  bool _verPass = false;
  bool _enviando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _registro = widget.iniciarEnRegistro;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    _usuario.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final state = AppScope.read(context);
    final usuario = _usuario.text.trim().toLowerCase();
    final pass = _pass.text;
    if (_registro) {
      if (_nombre.text.trim().length < 2) {
        setState(() => _error = 'Escribe tu nombre.');
        return;
      }
      if (usuario.length < 3 ||
          usuario.length > 24 ||
          !RegExp(r'^[a-z0-9._]+$').hasMatch(usuario)) {
        setState(() =>
            _error = 'El usuario debe tener de 3 a 24 letras o números, sin espacios.');
        return;
      }
      if (pass.length < 4) {
        setState(() => _error = 'La contraseña debe tener al menos 4 caracteres.');
        return;
      }
      final digitos = _telefono.text.replaceAll(RegExp(r'\D'), '');
      if (_telefono.text.trim().isNotEmpty && digitos.length < 6) {
        setState(() => _error = 'Escribe un teléfono válido.');
        return;
      }
    } else {
      if (usuario.isEmpty || pass.isEmpty) {
        setState(() => _error = 'Escribe tu usuario y contraseña.');
        return;
      }
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      if (_registro) {
        await state.register(
          nombre: _nombre.text.trim(),
          usuario: usuario,
          password: pass,
          telefono: _telefono.text.trim(),
        );
      } else {
        await state.login(usuario, pass);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() =>
            _error = _registro ? 'No se pudo crear la cuenta.' : 'No se pudo iniciar sesión.');
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModalShell(
      title: _registro ? 'Crear cuenta' : 'Iniciar sesión',
      icon: Icons.account_circle_rounded,
      iconColor: Brand.azul,
      maxWidth: 430,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Entra a tu cuenta para hacer tu pedido, pagar con QR y seguir su estado.',
              style: TextStyle(color: Brand.textoSuave, fontSize: 13.5),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ModoBtn(
                    label: 'Iniciar sesión',
                    icon: Icons.login_rounded,
                    color: Brand.azul,
                    selected: !_registro,
                    onTap: () => setState(() {
                      _registro = false;
                      _error = null;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModoBtn(
                    label: 'Crear cuenta',
                    icon: Icons.person_add_alt_1_rounded,
                    color: Brand.verdeOscuro,
                    selected: _registro,
                    onTap: () => setState(() {
                      _registro = true;
                      _error = null;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_registro) ...[
              TextField(
                controller: _nombre,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Tu nombre',
                  prefixIcon: Icon(Icons.person_rounded, color: Brand.rojo),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _telefono,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9 +]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Teléfono / WhatsApp (opcional)',
                  prefixIcon:
                      Icon(Icons.phone_rounded, color: Brand.verdeOscuro),
                ),
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _usuario,
              autofocus: !_registro,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Usuario',
                hintText: 'Ej: maria',
                prefixIcon:
                    Icon(Icons.alternate_email_rounded, color: Brand.morado),
                helperText: 'De 3 a 24 letras o números, sin espacios.',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pass,
              obscureText: !_verPass,
              onSubmitted: (_) => _enviar(),
              decoration: InputDecoration(
                labelText: 'Contraseña',
                prefixIcon: const Icon(Icons.key_rounded, color: Brand.amarillo),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _verPass = !_verPass),
                  icon: Icon(
                    _verPass
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: Brand.textoSuave,
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              ErrorBox(message: _error!),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _enviando ? null : _enviar,
              icon: _enviando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Icon(_registro
                      ? Icons.person_add_alt_1_rounded
                      : Icons.login_rounded),
              label: Text(_enviando
                  ? 'Espera...'
                  : _registro
                      ? 'Crear cuenta y entrar'
                      : 'Entrar'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _enviando
                  ? null
                  : () => setState(() {
                        _registro = !_registro;
                        _error = null;
                      }),
              child: Text(_registro
                  ? '¿Ya tienes cuenta? Inicia sesión'
                  : '¿No tienes cuenta? Crea una'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModoBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _ModoBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : Brand.borde,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: selected ? color : Brand.textoSuave),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? Brand.texto : Brand.textoSuave,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// MI CUENTA (modal)
// ============================================================
class AccountDialog extends StatefulWidget {
  const AccountDialog({super.key});

  @override
  State<AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<AccountDialog> {
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _pass = TextEditingController();
  bool _inicializado = false;
  bool _verPass = false;
  bool _guardando = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_inicializado) {
      _inicializado = true;
      final u = AppScope.read(context).user;
      _nombre.text = u?.nombre ?? '';
      _telefono.text = u?.telefono ?? '';
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final state = AppScope.read(context);
    if (_nombre.text.trim().length < 2) {
      setState(() => _error = 'Escribe tu nombre.');
      return;
    }
    if (_pass.text.isNotEmpty && _pass.text.length < 4) {
      setState(() => _error = 'La contraseña debe tener al menos 4 caracteres.');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await state.updateProfile(
        nombre: _nombre.text.trim(),
        telefono: _telefono.text.trim(),
        password: _pass.text.isEmpty ? null : _pass.text,
      );
      _pass.clear();
      if (mounted) showToast(context, 'Datos guardados.');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo guardar.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _salir() async {
    final state = AppScope.read(context);
    final ok = await confirmDialog(
      context,
      title: '¿Cerrar sesión?',
      message: 'Tendrás que iniciar sesión otra vez para ver tus pedidos.',
      confirmLabel: 'Cerrar sesión',
      icon: Icons.logout_rounded,
    );
    if (!ok) return;
    await state.logout();
    if (mounted) Navigator.of(context).pop('logout');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final u = state.user;
    return ModalShell(
      title: 'Mi cuenta',
      icon: Icons.account_circle_rounded,
      iconColor: Brand.azul,
      maxWidth: 450,
      footer: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Brand.rojo,
                side: const BorderSide(color: Brand.rojo),
              ),
              onPressed: _salir,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Cerrar sesión'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              onPressed: _guardando ? null : _guardar,
              icon: _guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_rounded, size: 18),
              label: Text(_guardando ? 'Guardando...' : 'Guardar'),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Brand.borde),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Brand.azul.withValues(alpha: 0.14),
                  child: Text(
                    (u?.nombre.isNotEmpty ?? false)
                        ? u!.nombre[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, color: Brand.azul),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u?.nombre ?? '',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Brand.texto)),
                      Text('@${u?.usuario ?? ''} · Cliente',
                          style: const TextStyle(
                              color: Brand.textoSuave, fontSize: 12.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nombre,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Tu nombre',
              prefixIcon: Icon(Icons.person_rounded, color: Brand.rojo),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _telefono,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9 +]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Teléfono / WhatsApp',
              prefixIcon: Icon(Icons.phone_rounded, color: Brand.verdeOscuro),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _pass,
            obscureText: !_verPass,
            decoration: InputDecoration(
              labelText: 'Nueva contraseña (opcional)',
              prefixIcon: const Icon(Icons.key_rounded, color: Brand.amarillo),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _verPass = !_verPass),
                icon: Icon(
                  _verPass
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: Brand.textoSuave,
                ),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            ErrorBox(message: _error!),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop('orders'),
            icon: const Icon(Icons.receipt_long_rounded, color: Brand.amarillo),
            label: const Text('Ver mis pedidos'),
          ),
          if (state.isStaff) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pop('admin'),
              icon: const Icon(Icons.admin_panel_settings_rounded,
                  color: Brand.morado),
              label: const Text('Abrir panel del local'),
            ),
          ],
        ],
      ),
    );
  }
}
