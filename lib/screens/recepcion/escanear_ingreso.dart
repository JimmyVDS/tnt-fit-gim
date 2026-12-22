import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/db.dart';
import '../../core/util.dart';
import 'resultado_ingreso.dart';

class EscanearIngreso extends StatefulWidget {
  const EscanearIngreso({super.key});
  @override
  State<EscanearIngreso> createState() => _EscanearIngresoState();
}

class _EscanearIngresoState extends State<EscanearIngreso> {
  bool _ocupado = false;

  Future<void> _detectar(BarcodeCapture captura) async {
    if (_ocupado || captura.barcodes.isEmpty) return;
    final codigo = captura.barcodes.first.rawValue;
    if (codigo == null || codigo.isEmpty) return;
    _ocupado = true;
    try {
      final r = await db.rpc('validar_ingreso', params: {'p_codigo': codigo});
      if (mounted) await mostrarResultadoIngreso(context, Map<String, dynamic>.from(r as Map));
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
    await Future.delayed(const Duration(milliseconds: 800));
    _ocupado = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ingreso / salida')),
      body: Stack(children: [
        MobileScanner(onDetect: _detectar),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            color: Colors.black54,
            padding: const EdgeInsets.all(16),
            child: const Text('Apunte al QR del cliente. Si ya está dentro, se marca su salida.',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 16)),
          ),
        ),
      ]),
    );
  }
}
