import 'package:flutter/material.dart';
import '../core/db.dart';

/// Muestra la imagen del QR de cobro de un propietario (bucket privado qr-cobro).
class QrCobro extends StatelessWidget {
  const QrCobro({super.key, required this.qrPath, required this.propietario});
  final String? qrPath;
  final String propietario;

  @override
  Widget build(BuildContext context) {
    if (qrPath == null || qrPath!.isEmpty) {
      return Text('$propietario no tiene un QR cargado. Pida al administrador que lo suba.',
          textAlign: TextAlign.center);
    }
    return FutureBuilder<String>(
      future: db.storage.from('qr-cobro').createSignedUrl(qrPath!, 600),
      builder: (context, snap) {
        if (snap.hasError) return const Text('No se pudo cargar el QR.');
        if (!snap.hasData) {
          return const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()));
        }
        return Column(children: [
          Text('QR de cobro de $propietario', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Image.network(snap.data!, height: 260, fit: BoxFit.contain),
        ]);
      },
    );
  }
}
