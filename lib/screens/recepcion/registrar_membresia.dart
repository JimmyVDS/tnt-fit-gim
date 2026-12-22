import 'package:flutter/material.dart';

import '../../core/db.dart';
import '../../core/util.dart';
import '../../widgets/extras_cobro.dart';
import '../../widgets/formulario_pago.dart';
import '../../widgets/qr_cobro.dart';
import 'buscar_cliente.dart';

/// Cobro de mensualidad: individual, dúo o trío, en efectivo, QR o mixto.
class RegistrarMembresia extends StatefulWidget {
  const RegistrarMembresia({super.key, required this.clientePrincipal});
  final Map<String, dynamic> clientePrincipal;
  @override
  State<RegistrarMembresia> createState() => _RegistrarMembresiaState();
}

class _RegistrarMembresiaState extends State<RegistrarMembresia> {
  List<Map<String, dynamic>> _planes = [];
  Map<String, dynamic>? _plan;
  Map<String, dynamic>? _gimnasio;
  late final List<Map<String, dynamic>> _clientes = [widget.clientePrincipal];
  late DateTime _inicio = _inicioSugerido();
  List<Map<String, dynamic>> _pagos = [];
  bool _pagoValido = false;
  double _montoQr = 0;
  bool _guardando = false;
  final _extras = ExtrasCobro();

  @override
  void dispose() {
    _extras.dispose();
    super.dispose();
  }

  DateTime get _hoy {
    final h = DateTime.now();
    return DateTime(h.year, h.month, h.day);
  }

  DateTime _inicioSugerido() {
    final hoy = DateTime.now();
    final fin = widget.clientePrincipal['fecha_fin'];
    if (fin != null) {
      final f = DateTime.parse('$fin');
      if (!f.isBefore(DateTime(hoy.year, hoy.month, hoy.day))) return f.add(const Duration(days: 1));
    }
    return DateTime(hoy.year, hoy.month, hoy.day);
  }

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final planes = await db.from('planes').select().eq('activo', true).order('dias', nullsFirst: true).order('personas').order('precio_por_persona');
      final gym = await db.from('propietarios').select().eq('es_gimnasio', true).limit(1).maybeSingle();
      setState(() {
        _planes = List<Map<String, dynamic>>.from(planes);
        _plan = _planes.isNotEmpty ? _planes.first : null;
        _gimnasio = gym;
      });
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  int get _personas => (_plan?['personas'] as int?) ?? 1;
  double get _total => aNum(_plan?['precio_por_persona']) * _personas;

  Future<void> _agregarAcompanante() async {
    final c = await Navigator.push<Map<String, dynamic>>(
        context, MaterialPageRoute(builder: (_) => const BuscarCliente(seleccionar: true)));
    if (c == null) return;
    if (_clientes.any((x) => x['id'] == c['id'])) {
      if (mounted) avisar(context, 'Ese cliente ya está en el grupo.', error: true);
      return;
    }
    setState(() => _clientes.add(c));
  }

  Future<void> _elegirFecha() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _inicio,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null) setState(() => _inicio = d);
  }

  Future<void> _confirmar() async {
    if (_clientes.length != _personas) {
      avisar(context, 'El plan ${_plan!['nombre']} requiere $_personas persona(s).', error: true);
      return;
    }
    setState(() => _guardando = true);
    try {
      final foto = await _extras.subirFoto();
      await db.rpc('registrar_membresia', params: {
        'p_clientes': _clientes.map((c) => c['id']).toList(),
        'p_plan': _plan!['id'],
        'p_inicio': fechaIso(_inicio),
        'p_pagos': _pagos,
        'p_descripcion': _extras.textoDescripcion,
        'p_comprobante': foto,
      });
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.check_circle, size: 56),
          title: const Text('Mensualidad registrada'),
          content: Text('${_plan!['nombre']} · ${bs(_total)}\nDesde ${fecha(_inicio)}'),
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
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mensualidad o sesión')),
      body: _plan == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              Text('Plan', style: tema.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final p in _planes)
                  ChoiceChip(
                    label: Text('${p['nombre']} · ${bs(p['precio_por_persona'])}${(p['personas'] as int) > 1 ? ' c/u' : ''}'),
                    selected: p['id'] == _plan!['id'],
                    onSelected: (_) => setState(() {
                      _plan = p;
                      // Una sesión es para hoy; la mensualidad sigue después del vencimiento actual
                      _inicio = p['dias'] == 1 ? _hoy : _inicioSugerido();
                      if (_clientes.length > _personas) _clientes.removeRange(_personas, _clientes.length);
                    }),
                  ),
              ]),
              const SizedBox(height: 16),
              Text('Personas (${_clientes.length} de $_personas)', style: tema.textTheme.titleMedium),
              for (final c in _clientes)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person),
                  title: Text('${c['nombre']} ${c['apellido']}'),
                  trailing: c == _clientes.first
                      ? null
                      : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => _clientes.remove(c))),
                ),
              if (_clientes.length < _personas)
                OutlinedButton.icon(
                    onPressed: _agregarAcompanante, icon: const Icon(Icons.person_add), label: const Text('Agregar acompañante')),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                title: Text('Desde ${fecha(_inicio)}'),
                subtitle: Text(duracionPlan(_plan!['dias'])),
                trailing: TextButton(onPressed: _elegirFecha, child: const Text('Cambiar')),
              ),
              const Divider(),
              Text('Total: ${bs(_total)}', style: tema.textTheme.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FormularioPago(
                total: _total,
                onCambio: (pagos, valido, qr) => setState(() {
                  _pagos = pagos;
                  _pagoValido = valido;
                  _montoQr = qr;
                }),
              ),
              if (_montoQr > 0 && _gimnasio != null) ...[
                const SizedBox(height: 16),
                QrCobro(qrPath: _gimnasio!['qr_path'] as String?, propietario: _gimnasio!['nombre'] as String),
              ],
              const SizedBox(height: 16),
              FormularioExtrasCobro(datos: _extras),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _guardando || !_pagoValido ? null : _confirmar,
                icon: const Icon(Icons.check),
                label: const Text('Listo, confirmar cobro'),
              ),
            ]),
    );
  }
}
