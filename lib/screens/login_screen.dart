import 'package:flutter/material.dart';
import '../core/db.dart';
import '../core/tema.dart';
import '../core/util.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool _cargando = false;

  Future<void> _ingresar() async {
    if (_correo.text.trim().isEmpty || _clave.text.isEmpty) {
      avisar(context, 'Escriba su correo y su contraseña.', error: true);
      return;
    }
    setState(() => _cargando = true);
    try {
      await db.auth.signInWithPassword(email: _correo.text.trim(), password: _clave.text);
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const LogoTnt(),
                const SizedBox(height: 12),
                Text('Horario: 7:30 a 22:30', style: tema.textTheme.bodySmall, textAlign: TextAlign.center),
                const SizedBox(height: 28),
                TextField(
                  controller: _correo,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'Correo'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _clave,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Contraseña'),
                  onSubmitted: (_) => _ingresar(),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _cargando ? null : _ingresar,
                  child: _cargando
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Ingresar'),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
