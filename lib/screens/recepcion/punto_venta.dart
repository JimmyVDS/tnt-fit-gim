import 'package:flutter/material.dart';

import '../../core/db.dart';
import '../../core/tema.dart';
import '../../core/util.dart';
import 'cobrar_venta.dart';

/// Venta de productos. Recepción elige productos por categoría; la app sabe
/// de quién es cada uno y al cobrar muestra el QR de ese propietario.
/// Cada venta es de un solo propietario, porque cada uno cobra con su QR.
class PuntoVenta extends StatefulWidget {
  const PuntoVenta({super.key});
  @override
  State<PuntoVenta> createState() => _PuntoVentaState();
}

class _PuntoVentaState extends State<PuntoVenta> {
  List<Map<String, dynamic>> _productos = [];
  List<String> _categorias = [];
  final Map<String, int> _carrito = {}; // producto_id -> cantidad
  String? _categoria; // null = todas
  String _buscar = '';
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final r = await db
          .from('productos')
          .select('*, propietarios!inner(id, nombre, qr_path, activo)')
          .eq('activo', true)
          .eq('propietarios.activo', true)
          .order('nombre');
      final c = await db.from('categorias').select('nombre').eq('activo', true).order('orden').order('nombre');
      final productos = List<Map<String, dynamic>>.from(r);
      final usadas = {for (final p in productos) p['categoria'] as String};
      if (!mounted) return;
      setState(() {
        _productos = productos;
        _categorias = [for (final x in c) if (usadas.contains(x['nombre'])) x['nombre'] as String];
        _carrito.removeWhere((id, _) => !productos.any((p) => p['id'] == id));
      });
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
    if (mounted) setState(() => _cargando = false);
  }

  Map<String, dynamic>? get _duenoCarrito {
    if (_carrito.isEmpty) return null;
    final p = _productos.firstWhere((x) => x['id'] == _carrito.keys.first);
    return Map<String, dynamic>.from(p['propietarios'] as Map);
  }

  List<Map<String, dynamic>> get _visibles => _productos.where((p) {
        if (_categoria != null && p['categoria'] != _categoria) return false;
        if (_buscar.isNotEmpty && !(p['nombre'] as String).toLowerCase().contains(_buscar)) return false;
        return true;
      }).toList();

  double get _total => _productos.fold<double>(0, (s, p) => s + aNum(p['precio']) * (_carrito[p['id']] ?? 0));
  int get _unidades => _carrito.values.fold(0, (a, b) => a + b);

  Future<void> _sumar(Map<String, dynamic> p, int delta) async {
    final dueno = _duenoCarrito;
    if (delta > 0 && dueno != null && dueno['id'] != p['propietario_id']) {
      final vaciar = await confirmar(
        context,
        'Otro propietario',
        '${p['nombre']} es de ${p['propietarios']['nombre']} y el carrito tiene productos de ${dueno['nombre']}.\n\n'
            'Cada uno cobra con su propio QR, así que se cobran por separado. '
            'Cobre primero lo que tiene o vacíe el carrito.',
        ok: 'Vaciar y empezar con este',
      );
      if (!vaciar) return;
      setState(() => _carrito.clear());
    }
    final actual = _carrito[p['id']] ?? 0;
    final nuevo = actual + delta;
    if (nuevo > (p['stock'] as int)) {
      if (mounted) avisar(context, 'Solo quedan ${p['stock']} unidades de ${p['nombre']}.', error: true);
      return;
    }
    setState(() {
      if (nuevo <= 0) {
        _carrito.remove(p['id']);
      } else {
        _carrito[p['id']] = nuevo;
      }
    });
  }

  Future<void> _cobrar() async {
    final dueno = _duenoCarrito!;
    final items = _productos
        .where((p) => (_carrito[p['id']] ?? 0) > 0)
        .map((p) => {...p, 'cantidad': _carrito[p['id']]})
        .toList();
    final vendido = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => CobrarVenta(propietario: dueno, items: items)));
    if (vendido == true) {
      setState(() => _carrito.clear());
      await _cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final dueno = _duenoCarrito;
    final visibles = _visibles;
    return Scaffold(
      appBar: AppBar(title: const Text('Vender productos')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: TextField(
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search), hintText: 'Buscar producto', isDense: true),
                  onChanged: (v) => setState(() => _buscar = v.trim().toLowerCase()),
                ),
              ),
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  children: [
                    FilterChip(
                        label: const Text('Todas'),
                        selected: _categoria == null,
                        onSelected: (_) => setState(() => _categoria = null)),
                    for (final c in _categorias)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: FilterChip(
                            label: Text(c), selected: _categoria == c, onSelected: (_) => setState(() => _categoria = c)),
                      ),
                  ],
                ),
              ),
              if (dueno != null)
                Container(
                  width: double.infinity,
                  color: tntRojoOscuro,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text('Venta de ${dueno['nombre']} · se cobra con su QR',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              const Divider(height: 1),
              Expanded(
                child: visibles.isEmpty
                    ? const Center(child: Text('No hay productos.'))
                    : RefreshIndicator(
                        onRefresh: _cargar,
                        child: ListView.separated(
                          itemCount: visibles.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final p = visibles[i];
                            final cant = _carrito[p['id']] ?? 0;
                            final otro = dueno != null && dueno['id'] != p['propietario_id'];
                            final stock = p['stock'] as int;
                            return ListTile(
                              title: Text(p['nombre'], style: TextStyle(color: otro ? Colors.white38 : null)),
                              subtitle: Text('${bs(p['precio'])} · ${p['propietarios']['nombre']} · Stock $stock',
                                  style: TextStyle(color: stock <= 0 ? colorVencido : (otro ? Colors.white30 : null))),
                              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                                IconButton(
                                    onPressed: cant > 0 ? () => _sumar(p, -1) : null,
                                    icon: const Icon(Icons.remove_circle_outline)),
                                SizedBox(
                                    width: 28,
                                    child: Text('$cant',
                                        textAlign: TextAlign.center,
                                        style: tema.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
                                IconButton(
                                    onPressed: stock > 0 ? () => _sumar(p, 1) : null,
                                    icon: const Icon(Icons.add_circle, color: tntRojo)),
                              ]),
                            );
                          },
                        ),
                      ),
              ),
            ]),
      bottomNavigationBar: _carrito.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: _cobrar,
                  icon: const Icon(Icons.qr_code_2),
                  label: Text('Cobrar $_unidades producto(s) · ${bs(_total)}'),
                ),
              ),
            ),
    );
  }
}
