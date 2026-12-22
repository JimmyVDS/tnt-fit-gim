import 'package:flutter/material.dart';
import '../../core/tema.dart';
import '../../core/util.dart';

/// Resultado del escaneo: ingreso, salida, fuera de horario o acceso denegado.
Future<void> mostrarResultadoIngreso(BuildContext context, Map<String, dynamic> r) {
  final encontrado = r['encontrado'] == true;
  final accion = r['accion'] as String? ?? (r['vigente'] == true ? 'ingreso' : 'denegado');
  final nombre = r['nombre'] ?? '';
  final vence = r['fecha_fin'] == null ? '' : 'Vigente hasta ${fecha(r['fecha_fin'])} (${r['dias_restantes']} días).';

  late final IconData icono;
  late final Color color;
  late final String titulo;
  late final String detalle;
  if (!encontrado) {
    icono = Icons.help;
    color = colorVencido;
    titulo = 'Código no registrado';
    detalle = 'El QR no corresponde a ningún cliente.';
  } else {
    switch (accion) {
      case 'ingreso':
        icono = Icons.login;
        color = colorVigente;
        titulo = 'Bienvenido, puede ingresar';
        detalle = '$nombre\n$vence';
      case 'salida':
        icono = Icons.logout;
        color = Colors.lightBlueAccent;
        titulo = 'Salida registrada';
        detalle = '$nombre\nIngresó a las ${hora(r['ingreso'])}. ¡Hasta pronto!';
      case 'fuera_horario':
        icono = Icons.schedule;
        color = Colors.orangeAccent;
        titulo = 'Fuera de horario';
        detalle = '$nombre\nEl gimnasio atiende de ${r['apertura']} a ${r['cierre']}.';
      default:
        icono = Icons.block;
        color = colorVencido;
        titulo = 'Mensualidad vencida';
        detalle = '$nombre\n${r['fecha_fin'] == null ? 'No tiene mensualidades registradas.' : 'Venció el ${fecha(r['fecha_fin'])}.'}'
            '\nSu QR no le da ingreso. Ofrezca renovar o cobrar una sesión (Bs 15).';
    }
  }

  return showDialog(
    context: context,
    builder: (c) => AlertDialog(
      icon: Icon(icono, color: color, size: 64),
      title: Text(titulo, style: TextStyle(color: color), textAlign: TextAlign.center),
      content: Text(detalle, textAlign: TextAlign.center),
      actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Aceptar'))],
    ),
  );
}
