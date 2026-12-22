import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/db.dart';
import '../core/util.dart';
import 'admin/admin_inicio.dart';
import 'cliente/cliente_inicio.dart';
import 'entrenador/entrenador_inicio.dart';
import 'login_screen.dart';
import 'mfa_screen.dart';
import 'recepcion/recepcion_inicio.dart';

/// Decide qué mostrar: inicio de sesión, verificación 2FA o la pantalla del rol.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: db.auth.onAuthStateChange,
      builder: (context, _) {
        final sesion = db.auth.currentSession;
        if (sesion == null) return const LoginScreen();
        return _InicioPorRol(key: ValueKey(sesion.user.id));
      },
    );
  }
}

class _InicioPorRol extends StatefulWidget {
  const _InicioPorRol({super.key});
  @override
  State<_InicioPorRol> createState() => _InicioPorRolState();
}

class _InicioPorRolState extends State<_InicioPorRol> {
  late Future<Map<String, dynamic>> _datos = _cargar();

  Future<Map<String, dynamic>> _cargar() async {
    final perfil = await db.from('perfiles').select().eq('id', db.auth.currentUser!.id).single();
    final cfg = await db.from('config_gimnasio').select('mfa_roles').eq('id', 1).maybeSingle();
    final rolesMfa = List<String>.from((cfg?['mfa_roles'] as List?) ?? const ['administrador', 'recepcion']);
    return {'perfil': perfil, 'pideMfa': rolesMfa.contains(perfil['rol'])};
  }

  Widget _mensaje(String texto) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(texto, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: () => db.auth.signOut(), child: const Text('Volver a iniciar sesión')),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _datos,
      builder: (context, snap) {
        if (snap.hasError) return _mensaje('No se pudo cargar su perfil.\n${mensajeError(snap.error!)}');
        if (!snap.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        final perfil = snap.data!['perfil'] as Map<String, dynamic>;
        if (perfil['activo'] == false) {
          return _mensaje('Su usuario está desactivado.\nHable con el administrador del gimnasio.');
        }
        if (snap.data!['pideMfa'] == true && nivelSesion() != 'aal2') {
          return PantallaMfa(
            nombre: '${perfil['nombre']}',
            onListo: () => setState(() {
              _datos = _cargar();
            }),
          );
        }
        return switch (perfil['rol']) {
          'recepcion' => RecepcionInicio(perfil: perfil),
          'entrenador' => EntrenadorInicio(perfil: perfil),
          'administrador' => AdminInicio(perfil: perfil),
          _ => ClienteInicio(perfil: perfil),
        };
      },
    );
  }
}