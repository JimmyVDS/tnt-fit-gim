import 'package:flutter/material.dart';

import '../../core/db.dart';
import '../../core/tema.dart';
import '../../core/util.dart';

class CerrarTurno extends StatefulWidget {
  const CerrarTurno({super.key, required this.resumen});
  final Map<String, dynamic> resumen;
  @override
  State<CerrarTurno> createState() => _CerrarTurnoState();
}

class _CerrarTurnoState extends State<CerrarTurno> {
  final _contado = TextEditingController();
  final _obs = TextEditingController();
  bool _guardando = false;

  Future<void> _cerrar() async {
    if (_contado.text.trim().isEmpty) {
      avisar(context, 'Escriba el efectivo que contó en la caja.', error: true);
      return;
    }
    setState(() => _guardando = true);
    try {
      final r = Map<String, dynamic>.from(await db.rpc('cerrar_turno', params: {
        'p_efectivo_contado': aNum(_contado.text.replaceAll(',', '.')),
        'p_observaciones': _obs.text.trim().isEmpty ? null : _obs.text.trim(),
      }) as Map);
      if (!mounted) return;
      final dif = aNum(r['diferencia']);
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Turno cerrado'),
          content: Text(
            'Esperado: ${bs(r['efectivo_esperado'])}\nContado: ${bs(r['efectivo_contado'])}\n'
            '${dif.abs() < 0.01 ? 'La caja cuadra.' : dif > 0 ? 'Sobrante: ${bs(dif)}' : 'Faltante: ${bs(-dif)}'}',
            style: TextStyle(color: dif.abs() < 0.01 ? colorVigente : colorVencido, fontSize: 16),
          ),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Aceptar'))],
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.resumen;
    final porProp = List<Map<String, dynamic>>.from((r['por_propietario'] as List?) ?? []);
    return Scaffold(
      appBar: AppBar(title: const Text('Cerrar turno')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Abierto el ${fecha(r['abierto_en'])}', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        _Fila('Efectivo inicial', bs(r['efectivo_inicial'])),
        _Fila('Cobrado en efectivo', bs(r['ventas_efectivo'])),
        _Fila('Cobrado por QR', bs(r['ventas_qr'])),
        _Fila('Efectivo esperado en caja', bs(r['efectivo_esperado']), fuerte: true),
        const Divider(),
        Text('Ventas por propietario', style: Theme.of(context).textTheme.titleMedium),
        for (final p in porProp) _Fila('${p['propietario']}', bs(p['total'])),
        if (porProp.isEmpty) const Text('Sin ventas en este turno.'),
        const Divider(),
        TextField(
          controller: _contado,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Efectivo contado en caja (Bs)'),
        ),
        const SizedBox(height: 12),
        TextField(controller: _obs, maxLines: 2, decoration: const InputDecoration(labelText: 'Observaciones (opcional)')),
        const SizedBox(height: 24),
        FilledButton(onPressed: _guardando ? null : _cerrar, child: const Text('Cerrar turno')),
      ]),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila(this.etiqueta, this.valor, {this.fuerte = false});
  final String etiqueta;
  final String valor;
  final bool fuerte;
  @override
  Widget build(BuildContext context) {
    final estilo = TextStyle(fontWeight: fuerte ? FontWeight.w700 : FontWeight.normal, fontSize: 16);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [Expanded(child: Text(etiqueta, style: estilo)), Text(valor, style: estilo)]),
    );
  }
}
