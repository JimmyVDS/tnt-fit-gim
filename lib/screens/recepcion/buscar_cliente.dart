import 'dart:async';
import 'package:flutter/material.dart';

import '../../core/db.dart';
import '../../core/util.dart';
import '../../widgets/estado_membresia.dart';
import 'registrar_membresia.dart';
import 'resultado_ingreso.dart';

/// Búsqueda de clientes. Con [seleccionar] = true, devuelve el cliente elegido
/// (se usa para agregar acompañantes en los planes dúo y trío).
class BuscarCliente extends StatefulWidget {
  const BuscarCliente({super.key, this.seleccionar = false});
  final bool seleccionar;
  @override
  State<BuscarCliente> createState() => _BuscarClienteState();
}

class _BuscarClienteState extends State<BuscarCliente> {
  final _texto = TextEditingController();
  List<Map<String, dynamic>> _resultados = [];
  bool _cargando = false;
  Timer? _espera;

  @override
  void initState() {
    super.initState();
    _buscar();
  }

  void _alEscribir(String _) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 350), _buscar);
  }

  Future<void> _buscar() async {
    setState(() => _cargando = true);
    try {
      final t = _texto.text.trim().replaceAll(RegExp(r'[,()%]'), '');
      var q = db.from('v_clientes_estado').select();
      if (t.isNotEmpty) q = q.or('nombre.ilike.%$t%,apellido.ilike.%$t%,ci.ilike.%$t%');
      final r = await q.order('apellido').limit(40);
      _resultados = List<Map<String, dynamic>>.from(r);
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
    if (mounted) setState(() => _cargando = false);
  }

  Future<void> _opciones(Map<String, dynamic> c) async {
    if (widget.seleccionar) {
      Navigator.pop(context, c);
      return;
    }
    await showModalBottomSheet(
      context: context,
      builder: (s) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${c['nombre']} ${c['apellido']}', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: EstadoMembresia(
                  vigente: c['vigente'] == true, fechaFin: c['fecha_fin'], diasRestantes: c['dias_restantes']),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.login),
              label: const Text('Registrar ingreso / salida'),
              onPressed: () async {
                Navigator.pop(s);
                try {
                  final r = await db.rpc('validar_ingreso', params: {'p_cliente': c['id']});
                  if (mounted) await mostrarResultadoIngreso(context, Map<String, dynamic>.from(r as Map));
                } catch (e) {
                  if (mounted) avisar(context, mensajeError(e), error: true);
                }
              },
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.autorenew),
              label: const Text('Cobrar mensualidad o sesión'),
              onPressed: () async {
                Navigator.pop(s);
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => RegistrarMembresia(clientePrincipal: c)));
                _buscar();
              },
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.seleccionar ? 'Elegir acompañante' : 'Buscar cliente')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _texto,
            onChanged: _alEscribir,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Nombre, apellido o CI'),
          ),
        ),
        if (_cargando) const LinearProgressIndicator(),
        Expanded(
          child: _resultados.isEmpty && !_cargando
              ? const Center(child: Text('No hay clientes que coincidan.'))
              : ListView.separated(
                  itemCount: _resultados.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final c = _resultados[i];
                    return ListTile(
                      title: Text('${c['apellido']}, ${c['nombre']}'),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: EstadoMembresia(
                              vigente: c['vigente'] == true,
                              fechaFin: c['fecha_fin'],
                              diasRestantes: c['dias_restantes']),
                        ),
                      ),
                      onTap: () => _opciones(c),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
