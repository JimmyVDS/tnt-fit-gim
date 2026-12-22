import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/db.dart';
import '../core/tema.dart';
import '../core/util.dart';

/// Verificación en dos pasos (2FA) con código TOTP de 6 dígitos
/// (Google Authenticator, Microsoft Authenticator, etc.).
/// La primera vez el usuario la configura; después solo escribe el código.
class PantallaMfa extends StatefulWidget {
  const PantallaMfa({super.key, required this.nombre, required this.onListo});
  final String nombre;
  final VoidCallback onListo;
  @override
  State<PantallaMfa> createState() => _PantallaMfaState();
}

class _PantallaMfaState extends State<PantallaMfa> {
  bool _cargando = true;
  bool _configurando = false;
  bool _verificando = false;
  String? _factorId;
  String? _uri;
  String? _secreto;
  String? _error;
  final _codigo = TextEditingController();

  @override
  void initState() {
    super.initState();
    _preparar();
  }

  Future<void> _preparar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final f = await db.auth.mfa.listFactors();
      final verificados = f.all.where((x) => x.status == FactorStatus.verified).toList();
      if (verificados.isNotEmpty) {
        _factorId = verificados.first.id;
        _configurando = false;
      } else {
        // Borra intentos de configuración que quedaron a medias
        for (final x in f.all.where((x) => x.status != FactorStatus.verified)) {
          try {
            await db.auth.mfa.unenroll(x.id);
          } catch (_) {}
        }
        final r = await db.auth.mfa.enroll(
          factorType: FactorType.totp,
          issuer: 'TNT-FIT',
          friendlyName: 'TNT-FIT ${DateTime.now().millisecondsSinceEpoch}',
        );
        _factorId = r.id;
        _uri = r.totp!.uri;
        _secreto = r.totp!.secret;
        _configurando = true;
      }
    } catch (e) {
      _error = mensajeError(e);
    }
    if (mounted) setState(() => _cargando = false);
  }

  Future<void> _verificar() async {
    final codigo = _codigo.text.replaceAll(' ', '');
    if (codigo.length != 6) {
      avisar(context, 'El código tiene 6 números.', error: true);
      return;
    }
    setState(() => _verificando = true);
    try {
      await db.auth.mfa.challengeAndVerify(factorId: _factorId!, code: codigo);
      widget.onListo();
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
      _codigo.clear();
    }
    if (mounted) setState(() => _verificando = false);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verificación en dos pasos'),
        actions: [
          IconButton(tooltip: 'Cerrar sesión', icon: const Icon(Icons.logout), onPressed: () => db.auth.signOut()),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      OutlinedButton(onPressed: _preparar, child: const Text('Reintentar')),
                    ]),
                  ),
                )
              : ListView(padding: const EdgeInsets.all(20), children: [
                  const Center(child: LogoTnt(alto: 120)),
                  const SizedBox(height: 8),
                  const Icon(Icons.shield, size: 36, color: tntRojo),
                  const SizedBox(height: 8),
                  Text('Hola, ${widget.nombre}', style: tema.textTheme.titleLarge, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  if (_configurando) ...[
                    const Text(
                      'Por seguridad del dinero del gimnasio, su usuario necesita un segundo paso. '
                      'Se configura una sola vez:',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    const _Paso('1', 'Instale "Google Authenticator" o "Microsoft Authenticator" desde Play Store.'),
                    const _Paso('2', 'En esa app toque "+" → "Ingresar clave de configuración" y pegue esta clave '
                        '(o escanee el QR desde otro celular):'),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(children: [
                          SelectableText(_secreto ?? '',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 16, letterSpacing: 1.5)),
                          TextButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: _secreto ?? ''));
                              avisar(context, 'Clave copiada.');
                            },
                            icon: const Icon(Icons.copy),
                            label: const Text('Copiar clave'),
                          ),
                          if (_uri != null)
                            QrImageView(data: _uri!, size: 180, backgroundColor: Colors.white),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const _Paso('3', 'Escriba aquí el código de 6 números que aparece en esa app.'),
                  ] else
                    const Text('Abra su app autenticadora y escriba el código de 6 números de TNT-FIT.',
                        textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _codigo,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 28, letterSpacing: 10, fontWeight: FontWeight.w700),
                    decoration: const InputDecoration(counterText: '', hintText: '000000'),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onSubmitted: (_) => _verificar(),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _verificando ? null : _verificar,
                    child: _verificando
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_configurando ? 'Activar y entrar' : 'Verificar'),
                  ),
                  const SizedBox(height: 12),
                  const Text('¿Perdió o cambió de celular? Pida al administrador que le quite la verificación '
                      'para configurarla de nuevo.',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
                ]),
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso(this.n, this.texto);
  final String n;
  final String texto;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(radius: 13, backgroundColor: tntRojo, child: Text(n, style: const TextStyle(color: Colors.white))),
          const SizedBox(width: 10),
          Expanded(child: Text(texto)),
        ]),
      );
}
