import 'package:flutter/material.dart';

import '../../core/db.dart';
import '../../core/tema.dart';
import '../../core/util.dart';

/// Catálogo de productos agrupado por categoría. Solo el administrador lo edita.
class TabProductos extends StatefulWidget {
  const TabProductos({super.key});
  @override
  State<TabProductos> createState() => _TabProductosState();
}

class _TabProductosState extends State<TabProductos> {
  List<Map<String, dynamic>> _productos = [];
  List<Map<String, dynamic>> _propietarios = [];
  List<String> _categorias = [];
  String? _filtroCategoria;
  String? _filtroPropietario;
  bool _verInactivos = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final pr = await db.from('propietarios').select().eq('es_gimnasio', false).eq('activo', true).order('nombre');
      final ca = await db.from('categorias').select().eq('activo', true).order('orden').order('nombre');
      final p = await db.from('productos').select('*, propietarios(nombre)').order('nombre');
      if (!mounted) return;
      setState(() {
        _propietarios = List<Map<String, dynamic>>.from(pr);
        _categorias = [for (final c in ca) c['nombre'] as String];
        _productos = List<Map<String, dynamic>>.from(p);
      });
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  Future<void> _entradaStock(Map<String, dynamic> p) async {
    final ctrl = TextEditingController();
    final motivo = TextEditingController();
    final ok = await dialogoForm(
      context,
      'Stock · ${p['nombre']}',
      (_) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Stock actual: ${p['stock']}'),
        const SizedBox(height: 12),
        TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          decoration: const InputDecoration(labelText: 'Unidades que ingresan', helperText: 'Use negativo para corregir (ej. -2)'),
        ),
        const SizedBox(height: 8),
        TextField(controller: motivo, decoration: const InputDecoration(labelText: 'Motivo (opcional)')),
      ]),
    );
    final n = int.tryParse(ctrl.text.trim());
    if (!ok || n == null || n == 0) return;
    try {
      await db.rpc('entrada_stock', params: {
        'p_producto': p['id'],
        'p_cantidad': n,
        'p_motivo': motivo.text.trim().isEmpty ? null : motivo.text.trim(),
      });
      _cargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  Future<void> _editar([Map<String, dynamic>? p]) async {
    if (_propietarios.isEmpty) {
      avisar(context, 'Primero registre un propietario en la pestaña Propietarios.', error: true);
      return;
    }
    if (_categorias.isEmpty) {
      avisar(context, 'Primero cree una categoría.', error: true);
      return;
    }
    final nombre = TextEditingController(text: p?['nombre'] ?? '');
    final precio = TextEditingController(text: p == null ? '' : aNum(p['precio']).toStringAsFixed(2));
    String categoria = (p?['categoria'] as String?) ?? (_filtroCategoria ?? _categorias.first);
    if (!_categorias.contains(categoria)) categoria = _categorias.first;
    String propietarioId = (p?['propietario_id'] as String?) ?? (_filtroPropietario ?? _propietarios.first['id'] as String);
    if (!_propietarios.any((x) => x['id'] == propietarioId)) propietarioId = _propietarios.first['id'] as String;
    bool activo = (p?['activo'] as bool?) ?? true;

    final ok = await dialogoForm(
      context,
      p == null ? 'Nuevo producto' : 'Editar producto',
      (setLocal) => Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
            controller: nombre,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nombre')),
        const SizedBox(height: 8),
        TextField(
          controller: precio,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Precio (Bs)'),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: categoria,
          decoration: const InputDecoration(labelText: 'Categoría'),
          items: [for (final c in _categorias) DropdownMenuItem(value: c, child: Text(c))],
          onChanged: (v) => setLocal(() => categoria = v ?? categoria),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: propietarioId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Propietario (a quién va el dinero)'),
          items: [
            for (final pr in _propietarios)
              DropdownMenuItem(value: pr['id'] as String, child: Text(pr['nombre'] as String, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => setLocal(() => propietarioId = v ?? propietarioId),
        ),
        if (p != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Disponible para la venta'),
            value: activo,
            onChanged: (v) => setLocal(() => activo = v),
          ),
      ]),
      ok: p == null ? 'Crear' : 'Guardar',
    );
    if (!ok) return;
    final valorPrecio = double.tryParse(precio.text.replaceAll(',', '.').trim());
    if (nombre.text.trim().isEmpty || valorPrecio == null || valorPrecio < 0) {
      if (mounted) avisar(context, 'Escriba un nombre y un precio válido.', error: true);
      return;
    }
    final datos = {
      'nombre': nombre.text.trim(),
      'precio': valorPrecio,
      'categoria': categoria,
      'propietario_id': propietarioId,
      'activo': activo,
    };
    try {
      if (p == null) {
        await db.from('productos').insert(datos);
        if (mounted) avisar(context, 'Producto creado. Cargue su stock con el botón ⊞.');
      } else {
        await db.from('productos').update(datos).eq('id', p['id']);
        if (mounted) avisar(context, 'Producto actualizado.');
      }
      _cargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final visibles = _productos.where((p) {
      if (!_verInactivos && p['activo'] != true) return false;
      if (_filtroCategoria != null && p['categoria'] != _filtroCategoria) return false;
      if (_filtroPropietario != null && p['propietario_id'] != _filtroPropietario) return false;
      return true;
    }).toList();
    final grupos = <String, List<Map<String, dynamic>>>{};
    for (final c in _categorias) {
      grupos[c] = [];
    }
    for (final p in visibles) {
      grupos.putIfAbsent('${p['categoria']}', () => []).add(p);
    }
    grupos.removeWhere((_, v) => v.isEmpty);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editar(), icon: const Icon(Icons.add), label: const Text('Producto')),
      body: Column(children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: [
              ActionChip(
                avatar: const Icon(Icons.category, size: 18),
                label: const Text('Categorías'),
                onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const PantallaCategorias()));
                  _cargar();
                },
              ),
              const SizedBox(width: 8),
              FilterChip(
                  label: const Text('Todas'),
                  selected: _filtroCategoria == null,
                  onSelected: (_) => setState(() => _filtroCategoria = null)),
              for (final c in _categorias)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: FilterChip(
                      label: Text(c),
                      selected: _filtroCategoria == c,
                      onSelected: (_) => setState(() => _filtroCategoria = c)),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
          child: Row(children: [
            Expanded(
              child: DropdownButton<String?>(
                isExpanded: true,
                value: _filtroPropietario,
                hint: const Text('Todos los propietarios'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Todos los propietarios')),
                  for (final pr in _propietarios)
                    DropdownMenuItem<String?>(value: pr['id'] as String, child: Text(pr['nombre'] as String, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _filtroPropietario = v),
              ),
            ),
            const SizedBox(width: 8),
            const Text('Inactivos'),
            Switch(value: _verInactivos, onChanged: (v) => setState(() => _verInactivos = v)),
          ]),
        ),
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _cargar,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 88),
              children: [
                if (visibles.isEmpty)
                  const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No hay productos con este filtro.'))),
                for (final g in grupos.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Text('${g.key.toUpperCase()} (${g.value.length})',
                        style: tema.textTheme.labelLarge?.copyWith(color: tntRojo, letterSpacing: 1.2, fontWeight: FontWeight.w800)),
                  ),
                  for (final p in g.value)
                    ListTile(
                      onTap: () => _editar(p),
                      title: Text(p['nombre'] as String,
                          style: p['activo'] == true
                              ? null
                              : const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey)),
                      subtitle: Text('${p['propietarios']?['nombre'] ?? ''} · ${bs(p['precio'])}'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('Stock ${p['stock']}',
                            style: TextStyle(
                                color: (p['stock'] as int) <= 0 ? colorVencido : null, fontWeight: FontWeight.w600)),
                        IconButton(
                            tooltip: 'Cargar stock',
                            icon: const Icon(Icons.add_box_outlined),
                            onPressed: () => _entradaStock(p)),
                      ]),
                    ),
                ],
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

/// Catálogos (categorías): crear uno nuevo, renombrar o desactivar.
class PantallaCategorias extends StatefulWidget {
  const PantallaCategorias({super.key});
  @override
  State<PantallaCategorias> createState() => _PantallaCategoriasState();
}

class _PantallaCategoriasState extends State<PantallaCategorias> {
  List<Map<String, dynamic>> _lista = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final r = await db.from('categorias').select().order('orden').order('nombre');
      if (mounted) setState(() => _lista = List<Map<String, dynamic>>.from(r));
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  Future<void> _editar([Map<String, dynamic>? c]) async {
    final nombre = TextEditingController(text: c?['nombre'] ?? '');
    final orden = TextEditingController(text: '${c?['orden'] ?? 50}');
    bool activo = (c?['activo'] as bool?) ?? true;
    final ok = await dialogoForm(
      context,
      c == null ? 'Nueva categoría' : 'Editar categoría',
      (setLocal) => Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
            controller: nombre,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nombre (ej. Bebidas, Ropa, Suplementos)')),
        const SizedBox(height: 8),
        TextField(
            controller: orden,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Orden en la lista (1 = primero)')),
        if (c != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Activa'),
            value: activo,
            onChanged: (v) => setLocal(() => activo = v),
          ),
      ]),
      ok: c == null ? 'Crear' : 'Guardar',
    );
    if (!ok || nombre.text.trim().isEmpty) return;
    final datos = {'nombre': nombre.text.trim(), 'orden': int.tryParse(orden.text) ?? 50, 'activo': activo};
    try {
      if (c == null) {
        await db.from('categorias').insert(datos);
      } else {
        await db.from('categorias').update(datos).eq('id', c['id']);
      }
      _cargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Categorías del catálogo')),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editar(), icon: const Icon(Icons.add), label: const Text('Categoría')),
      body: ListView(padding: const EdgeInsets.only(bottom: 88), children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('Si cambia el nombre de una categoría, sus productos se actualizan solos. '
              'Una categoría desactivada ya no aparece para nuevos productos.'),
        ),
        for (final c in _lista)
          ListTile(
            onTap: () => _editar(c),
            leading: CircleAvatar(backgroundColor: tntRojoOscuro, child: Text('${c['orden']}', style: const TextStyle(color: Colors.white, fontSize: 12))),
            title: Text(c['nombre'] as String,
                style: c['activo'] == true ? null : const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey)),
            trailing: const Icon(Icons.edit),
          ),
      ]),
    );
  }
}
