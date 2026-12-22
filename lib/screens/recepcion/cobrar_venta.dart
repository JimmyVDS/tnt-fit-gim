import 'package:flutter/material.dart';

import '../../core/db.dart';
import '../../core/tema.dart';
import '../../core/util.dart';
import '../../widgets/extras_cobro.dart';
import '../../widgets/formulario_pago.dart';
import '../../widgets/qr_cobro.dart';

/// Cobro de productos de UN propietario. Su QR se muestra de inmediato para
/// que el cliente pague a la persona correcta.
class CobrarVenta extends StatefulWidget {
  const CobrarVenta({super.key, required this.propietario, required this.items});
  final Map<String, dynamic> propietario;
  final List<Map<String, dynamic>> items; // productos con 'cantidad'
  @override
  State<CobrarVenta> createState() => _CobrarVentaState();
}

class _CobrarVentaState extends State<CobrarVenta> {
  List<Map<String, dynamic>> _pagos = [];
  bool _valido = false;
  double _montoQr = 0;
  bool _guardando = false;
  final _extras = ExtrasCobro();

  double get _total => widget.items.fold<double>(0, (s, p) => s + aNum(p['precio']) * (p['cantidad'] as int));

  @override
  void dispose() {
    _extras.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    setState(() => _guardando = true);
    try {
      final foto = await _extras.subirFoto();
      await db.rpc('registrar_venta', params: {
        'p_propietario': widget.propietario['id'],
        'p_items': [for (final p in widget.items) {'producto_id': p['id'], 'cantidad': p['cantidad']}],
        'p_pagos': _pagos,
        'p_descripcion': _extras.textoDescripcion,
        'p_comprobante': foto,
      });
      if (!mounted) return;
      avisar(context, 'Venta registrada: ${bs(_total)}');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Cobrar · ${widget.propietario['nombre']}', overflow: TextOverflow.ellipsis)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: QrCobro(qrPath: widget.propietario['qr_path'] as String?, propietario: widget.propietario['nombre'] as String),
          ),
        ),
        const SizedBox(height: 8),
        for (final p in widget.items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${p['cantidad']} × ${p['nombre']}'),
            trailing: Text(bs(aNum(p['precio']) * (p['cantidad'] as int))),
          ),
        const Divider(),
        Text('Total: ${bs(_total)}',
            style: tema.textTheme.headlineSmall?.copyWith(color: tntRojo, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FormularioPago(
          total: _total,
          onCambio: (pagos, valido, qr) => setState(() {
            _pagos = pagos;
            _valido = valido;
            _montoQr = qr;
          }),
        ),
        if (_montoQr > 0)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Revise en el celular del cliente que el pago QR llegó a este propietario antes de confirmar.',
                textAlign: TextAlign.center),
          ),
        const SizedBox(height: 16),
        FormularioExtrasCobro(datos: _extras),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _guardando || !_valido ? null : _confirmar,
          icon: _guardando
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.check),
          label: const Text('Listo, confirmar venta'),
        ),
      ]),
    );
  }
}
