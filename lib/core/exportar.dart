import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Número con coma decimal, como lo espera Excel en Bolivia.
String numCsv(dynamic v) {
  final n = v == null ? 0.0 : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0);
  return n.toStringAsFixed(2).replaceAll('.', ',');
}

/// Crea un archivo CSV (se abre en Excel o Google Sheets) y abre el menú
/// para guardarlo en Drive, enviarlo por WhatsApp o correo, etc.
Future<void> compartirCsv(String nombreArchivo, List<String> encabezados, List<List<Object?>> filas) async {
  String celda(Object? v) {
    final s = v == null ? '' : '$v';
    final escapar = s.contains(';') || s.contains('"') || s.contains('\n');
    return escapar ? '"${s.replaceAll('"', '""')}"' : s;
  }

  final buf = StringBuffer('﻿'); // para que Excel lea bien las tildes
  buf.writeln(encabezados.map(celda).join(';'));
  for (final f in filas) {
    buf.writeln(f.map(celda).join(';'));
  }
  final dir = await getTemporaryDirectory();
  final archivo = File('${dir.path}/$nombreArchivo');
  await archivo.writeAsString(buf.toString(), encoding: utf8);
  await SharePlus.instance.share(ShareParams(
    files: [XFile(archivo.path, mimeType: 'text/csv')],
    subject: nombreArchivo,
    text: 'Reporte TNT-FIT',
  ));
}
