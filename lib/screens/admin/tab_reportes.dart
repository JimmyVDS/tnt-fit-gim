import 'package:flutter/material.dart';

import '../../core/db.dart';
import '../../core/exportar.dart';
import '../../core/tema.dart';
import '../../core/util.dart';

/// Ventas por propietario, productos más vendidos y descarga en Excel (CSV).
class TabReportes extends StatefulWidget {
  const TabReportes({super.key});
  @override
  State<TabReportes> createState() => _TabReportesState();
}

class _TabReportesState extends State<TabReportes> {
  late DateTime _desde = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _hasta = DateTime.now();
  List<Map<String, dynamic>> _porPropietario = [];
  List<Map<String, dynamic>> _top = [];
  bool _cargando = false;

  Map<String, dynamic> get _periodo => {'p_desde': fechaIso(_desde), 'p_hasta': fechaIso(_hasta)};
  String get _sufijo => '${fechaIso(_desde)}_a_${fechaIso(_hasta)}';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    try {
      final a = await db.rpc('reporte_propietarios', params: _periodo);
      final b = await db.rpc('productos_mas_vendidos', params: _periodo);
      _porPropietario = List<Map<String, dynamic>>.from(a as List);
      _top = List<Map<String, dynamic>>.from(b as List);
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
    if (mounted) setState(() => _cargando = false);
  }

  Future<void> _elegirPeriodo() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2026),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _desde, end: _hasta),
    );
    if (r == null) return;
    setState(() {
      _desde = r.start;
      _hasta = r.end;
    });
    _cargar();
  }

  Future<void> _descargarVentas() async {
    try {
      final r = List<Map<String, dynamic>>.from(await db.rpc('ventas_periodo', params: _periodo) as List);
      await compartirCsv('ventas_$_sufijo.csv', [
        'Fecha', 'Hora', 'Tipo', 'Turno', 'Propietario', 'Recepcionista', 'Cliente', 'Detalle',
        'Total', 'Efectivo', 'QR', 'N.° comprobante QR', 'Descripción', 'Con foto',
      ], [
        for (final v in r)
          [
            fecha(v['fecha']), hora(v['fecha']), v['tipo'], v['turno'], v['propietario'], v['recepcionista'],
            v['cliente'], v['detalle'], numCsv(v['total']), numCsv(v['efectivo']), numCsv(v['qr']),
            v['referencia_qr'], v['descripcion'], v['comprobante_path'] == null ? 'No' : 'Sí',
          ],
      ]);
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  Future<void> _descargarProductos() async {
    try {
      await compartirCsv('productos_mas_vendidos_$_sufijo.csv', ['Producto', 'Categoría', 'Propietario', 'Unidades', 'Total Bs'], [
        for (final p in _top) [p['producto'], p['categoria'], p['propietario'], p['unidades'], numCsv(p['total'])],
      ]);
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final total = _porPropietario.fold<double>(0, (s, f) => s + aNum(f['total']));
    final maxUnidades = _top.isEmpty ? 1 : _top.map((p) => (p['unidades'] as num).toInt()).reduce((a, b) => a > b ? a : b);
    final porCategoria = <String, double>{};
    for (final p in _top) {
      porCategoria.update('${p['categoria']}', (v) => v + aNum(p['total']), ifAbsent: () => aNum(p['total']));
    }

    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        OutlinedButton.icon(
          onPressed: _elegirPeriodo,
          icon: const Icon(Icons.date_range),
          label: Text('${fecha(_desde)} al ${fecha(_hasta)}'),
        ),
        if (_cargando) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
        const SizedBox(height: 16),
        Text('Ventas por propietario', style: tema.textTheme.titleLarge),
        const SizedBox(height: 4),
        for (final f in _porPropietario)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text('${f['propietario']}', style: tema.textTheme.titleMedium)),
                  Text(bs(f['total']), style: tema.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 6),
                Wrap(spacing: 16, runSpacing: 4, children: [
                  Text('Ventas: ${f['ventas']}'),
                  Text('Efectivo: ${bs(f['efectivo'])}'),
                  Text('QR: ${bs(f['qr'])}'),
                ]),
              ]),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('Total del periodo: ${bs(total)}',
              style: tema.textTheme.titleMedium?.copyWith(color: tntRojo, fontWeight: FontWeight.w800)),
        ),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => ListaVentas(desde: _desde, hasta: _hasta))),
                icon: const Icon(Icons.receipt_long),
                label: const Text('Ver ventas')),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
                onPressed: _descargarVentas, icon: const Icon(Icons.download), label: const Text('Descargar')),
          ),
        ]),
        const SizedBox(height: 24),
        Text('Productos más vendidos', style: tema.textTheme.titleLarge),
        const SizedBox(height: 8),
        if (_top.isEmpty) const Text('Todavía no hay ventas de productos en este periodo.'),
        for (final (i, p) in _top.take(15).indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                SizedBox(width: 26, child: Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.w800))),
                Expanded(child: Text('${p['producto']}', overflow: TextOverflow.ellipsis)),
                Text('${p['unidades']} u · ${bs(p['total'])}'),
              ]),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 26),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (p['unidades'] as num) / maxUnidades,
                    minHeight: 8,
                    color: tntRojo,
                    backgroundColor: Colors.white10,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 26, top: 2),
                child: Text('${p['categoria']} · ${p['propietario']}', style: tema.textTheme.bodySmall),
              ),
            ]),
          ),
        if (porCategoria.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Por categoría', style: tema.textTheme.titleMedium),
          for (final e in porCategoria.entries)
            ListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(e.key), trailing: Text(bs(e.value))),
        ],
        if (_top.isNotEmpty)
          OutlinedButton.icon(
              onPressed: _descargarProductos, icon: const Icon(Icons.download), label: const Text('Descargar productos')),
        const SizedBox(height: 24),
      ]),
    );
  }
}

/// Lista de ventas del periodo, con descripción y foto del comprobante.
class ListaVentas extends StatelessWidget {
  const ListaVentas({super.key, required this.desde, required this.hasta});
  final DateTime desde;
  final DateTime hasta;

  void _verFoto(BuildContext context, String ruta) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        contentPadding: const EdgeInsets.all(8),
        content: FutureBuilder<String>(
          future: db.storage.from('comprobantes').createSignedUrl(ruta, 600),
          builder: (c, s) => s.hasError
              ? const Text('No se pudo cargar la foto.')
              : !s.hasData
                  ? const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()))
                  : InteractiveViewer(child: Image.network(s.data!)),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cerrar'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Ventas ${fecha(desde)} – ${fecha(hasta)}')),
      body: FutureBuilder(
        future: db.rpc('ventas_periodo', params: {'p_desde': fechaIso(desde), 'p_hasta': fechaIso(hasta)}),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text(mensajeError(snap.error!)));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final ventas = List<Map<String, dynamic>>.from(snap.data as List).reversed.toList();
          if (ventas.isEmpty) return const Center(child: Text('No hay ventas en este periodo.'));
          return ListView.separated(
            itemCount: ventas.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final v = ventas[i];
              final foto = v['comprobante_path'] as String?;
              final pago = [
                if (aNum(v['efectivo']) > 0) 'Efectivo ${bs(v['efectivo'])}',
                if (aNum(v['qr']) > 0) 'QR ${bs(v['qr'])}',
              ].join(' + ');
              return ListTile(
                isThreeLine: true,
                leading: Icon(v['tipo'] == 'membresia' ? Icons.card_membership : Icons.shopping_bag, color: tntRojo),
                title: Text('${v['detalle'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text([
                  '${fechaHora(v['fecha'])} · ${v['propietario']}',
                  '$pago · cobró ${v['recepcionista'] ?? '—'}${v['cliente'] != null ? ' · ${v['cliente']}' : ''}',
                  if (v['descripcion'] != null) '📝 ${v['descripcion']}',
                ].join('\n')),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(bs(v['total']), style: const TextStyle(fontWeight: FontWeight.w800)),
                  if (foto != null)
                    InkWell(
                      onTap: () => _verFoto(context, foto),
                      child: const Padding(padding: EdgeInsets.only(top: 4), child: Icon(Icons.photo, size: 22)),
                    ),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}
