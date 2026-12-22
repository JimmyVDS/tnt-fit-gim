import 'package:flutter/material.dart';

import '../../core/db.dart';
import '../../core/util.dart';
import '../../widgets/aforo_chip.dart';
import '../../widgets/boton_salir.dart';
import 'buscar_cliente.dart';
import 'cerrar_turno.dart';
import 'escanear_ingreso.dart';
import 'nuevo_cliente.dart';
import 'punto_venta.dart';

class RecepcionInicio extends StatefulWidget {
  const RecepcionInicio({super.key, required this.perfil});
  final Map<String, dynamic> perfil;
  @override
  State<RecepcionInicio> createState() => _RecepcionInicioState();
}

class _RecepcionInicioState extends State<RecepcionInicio> {
  Map<String, dynamic>? _turno;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarTurno();
  }

  Future<void> _cargarTurno() async {
    setState(() => _cargando = true);
    try {
      final r = await db.rpc('resumen_turno');
      _turno = r == null ? null : Map<String, dynamic>.from(r as Map);
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
    if (mounted) setState(() => _cargando = false);
  }

  Future<void> _abrirTurno() async {
    final ctrl = TextEditingController(text: '0');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Abrir turno'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Efectivo con el que inicia la caja (Bs)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Abrir turno')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await db.rpc('abrir_turno', params: {'p_efectivo_inicial': aNum(ctrl.text.replaceAll(',', '.'))});
      if (mounted) avisar(context, 'Turno abierto.');
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
    _cargarTurno();
  }

  Future<void> _ir(Widget pantalla) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => pantalla));
    _cargarTurno();
  }

  @override
  Widget build(BuildContext context) {
    final abierto = _turno != null;
    return Scaffold(
      appBar: AppBar(
          title: Text('Recepción · ${widget.perfil['nombre']}', overflow: TextOverflow.ellipsis),
          actions: const [AforoChip(), BotonSalir()]),
      body: RefreshIndicator(
        onRefresh: _cargarTurno,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _cargando
                  ? const Center(child: CircularProgressIndicator())
                  : abierto
                      ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_turno!['turno'] == 'tarde' ? 'Turno tarde (14:30 – 22:30)' : 'Turno mañana (7:30 – 14:30)',
                              style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 8),
                          Text('Ventas: ${_turno!['cantidad_ventas']}'),
                          Text('Efectivo: ${bs(_turno!['ventas_efectivo'])}   QR: ${bs(_turno!['ventas_qr'])}'),
                          Text('Efectivo esperado en caja: ${bs(_turno!['efectivo_esperado'])}'),
                        ])
                      : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Text('No hay un turno abierto', style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 4),
                          const Text('Abra su turno para cobrar mensualidades y vender productos.'),
                          const SizedBox(height: 12),
                          FilledButton.icon(onPressed: _abrirTurno, icon: const Icon(Icons.lock_open), label: const Text('Abrir turno')),
                        ]),
            ),
          ),
          const SizedBox(height: 8),
          _Accion(Icons.qr_code_scanner, 'Ingreso / salida', 'Escanear el QR: si está dentro, marca su salida',
              () => _ir(const EscanearIngreso())),
          _Accion(Icons.search, 'Buscar cliente', 'Ver vencimiento, ingreso/salida, renovar o cobrar sesión',
              () => _ir(const BuscarCliente())),
          _Accion(Icons.person_add, 'Nuevo cliente', 'Registrar, crear su cuenta y cobrar su plan',
              abierto ? () => _ir(const NuevoCliente()) : null),
          _Accion(Icons.shopping_cart, 'Vender productos', 'Productos de cada propietario',
              abierto ? () => _ir(const PuntoVenta()) : null),
          _Accion(Icons.lock, 'Cerrar turno', 'Contar el efectivo y cerrar la caja',
              abierto ? () => _ir(CerrarTurno(resumen: _turno!)) : null),
        ]),
      ),
    );
  }
}

class _Accion extends StatelessWidget {
  const _Accion(this.icono, this.titulo, this.subtitulo, this.onTap);
  final IconData icono;
  final String titulo;
  final String subtitulo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        enabled: onTap != null,
        leading: Icon(icono, size: 32),
        title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(onTap == null ? 'Requiere un turno abierto' : subtitulo),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
