import 'db.dart';

/// Llama a la Edge Function que crea y administra usuarios en el servidor.
/// La clave secreta nunca está en la app.
Future<Map<String, dynamic>> gestionarUsuarios(Map<String, dynamic> datos) async {
  final r = await db.functions.invoke('gestionar-usuarios', body: datos);
  final d = r.data;
  return d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
}

const rolesUsuario = {
  'administrador': 'Administrador',
  'recepcion': 'Recepción',
  'entrenador': 'Entrenador',
  'cliente': 'Cliente',
};
