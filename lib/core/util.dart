import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'db.dart';

/// Convierte un valor de la base de datos (int, double o texto) a double.
double aNum(dynamic v) => v == null ? 0 : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0);

String bs(dynamic monto) => 'Bs ${aNum(monto).toStringAsFixed(2)}';

String _dos(int n) => n.toString().padLeft(2, '0');

String fecha(dynamic valor) {
  if (valor == null) return '—';
  final d = valor is DateTime ? valor : DateTime.parse('$valor').toLocal();
  return '${_dos(d.day)}/${_dos(d.month)}/${d.year}';
}

String hora(dynamic valor) {
  if (valor == null) return '—';
  final d = valor is DateTime ? valor : DateTime.parse('$valor').toLocal();
  return '${_dos(d.hour)}:${_dos(d.minute)}';
}

String fechaHora(dynamic valor) => valor == null ? '—' : '${fecha(valor)} ${hora(valor)}';

String fechaIso(DateTime d) => '${d.year}-${_dos(d.month)}-${_dos(d.day)}';

/// Texto de la duración de un plan (dias null = un mes calendario).
String duracionPlan(dynamic dias) {
  if (dias == null) return 'Dura un mes';
  final d = dias is int ? dias : int.tryParse('$dias') ?? 30;
  if (d == 1) return 'Dura 1 día';
  if (d % 30 == 0) return 'Dura ${d ~/ 30} mes(es)';
  return 'Dura $d días';
}

/// Nivel de seguridad de la sesión: 'aal1' (solo contraseña) o 'aal2' (con código 2FA).
String nivelSesion() {
  final token = db.auth.currentSession?.accessToken;
  if (token == null) return 'aal1';
  try {
    final partes = token.split('.');
    final datos = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(partes[1])))) as Map;
    return (datos['aal'] ?? 'aal1') as String;
  } catch (_) {
    return 'aal1';
  }
}

/// Mensaje de error comprensible para el usuario.
String mensajeError(Object e) {
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return 'Correo o contraseña incorrectos.';
    if (m.contains('banned')) return 'Su usuario está desactivado. Hable con el administrador.';
    if (m.contains('invalid totp') || m.contains('invalid code') || m.contains('expired')) {
      return 'Código incorrecto o vencido. Escriba el código que muestra ahora su app.';
    }
    return e.message;
  }
  if (e is FunctionException) {
    final d = e.details;
    if (d is Map && d['error'] != null) return '${d['error']}';
    return 'Error del servidor (${e.status}). Revise que la función gestionar-usuarios esté publicada.';
  }
  if (e is PostgrestException) return e.message;
  if (e is StorageException) return e.message;
  // Muestra el detalle técnico para poder diagnosticar el problema
  final detalle = e.toString().split('\n').first;
  final corto = detalle.length > 160 ? detalle.substring(0, 160) : detalle;
  return 'No se pudo completar la operación.\n${e.runtimeType}: $corto';
}

void avisar(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(texto),
    backgroundColor: error ? Theme.of(context).colorScheme.error : null,
  ));
}

/// Diálogo con un formulario. Devuelve true si se pulsó el botón principal.
Future<bool> dialogoForm(BuildContext context, String titulo, Widget Function(StateSetter) contenido,
    {String ok = 'Guardar'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setLocal) => AlertDialog(
        title: Text(titulo),
        content: SingleChildScrollView(child: contenido(setLocal)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(ok)),
        ],
      ),
    ),
  );
  return r == true;
}

/// Pide confirmación antes de una acción delicada.
Future<bool> confirmar(BuildContext context, String titulo, String texto, {String ok = 'Sí'}) =>
    dialogoForm(context, titulo, (_) => Text(texto), ok: ok);