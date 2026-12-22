import 'package:flutter/material.dart';

import '../../core/db.dart';
import '../../core/tema.dart';
import '../../core/util.dart';

/// Mensualidades y sesiones: precios, cantidad de personas y duración.
class TabPlanes extends StatefulWidget {
  const TabPlanes({super.key});
  @override
  State<TabPlanes> createState() => _TabPlanesState();
}

class _TabPlanesState extends State<TabPlanes> {
  List<Map<String, dynamic>> _planes = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final r = await db.from('planes').select().order('activo', ascending: false).order('personas').order('precio_por_persona');
      if (mounted) setState(() => _planes = List<Map<String, dynamic>>.from(r));
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  Future<void> _editar([Map<String, dynamic>? p]) async {
    final nombre = TextEditingController(text: p?['nombre'] ?? '');
    final precio = TextEditingController(text: p == null ? '' : aNum(p['precio_por_persona']).toStringAsFixed(2));
    final dias = TextEditingController(text: p?['dias']?.toString() ?? '');
    int personas = (p?['personas'] as int?) ?? 1;
    bool mensual = p == null || p['dias'] == null;
    bool activo = (p?['activo'] as bool?) ?? true;

    final ok = await dialogoForm(
      context,
      p == null ? 'Nuevo plan' : 'Editar plan',
      (setLocal) => Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nombre, decoration: const InputDecoration(labelText: 'Nombre (ej. Individual, CrossFit)')),
        const SizedBox(height: 8),
        TextField(
          controller: precio,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Precio por persona (Bs)'),
        ),
        const SizedBox(height: 12),
        const Align(alignment: Alignment.centerLeft, child: Text('Personas')),
        const SizedBox(height: 4),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 1, label: Text('1')),
            ButtonSegment(value: 2, label: Text('2')),
            ButtonSegment(value: 3, label: Text('3')),
          ],
          selected: {personas},
          onSelectionChanged: (s) => setLocal(() => personas = s.first),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Dura un mes'),
          subtitle: const Text('Apáguelo para indicar días (1 = sesión, 90 = 3 meses)'),
          value: mensual,
          onChanged: (v) => setLocal(() => mensual = v),
        ),
        if (!mensual)
          TextField(
            controller: dias,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Duración en días'),
          ),
        if (p != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Activo (se puede cobrar)'),
            value: activo,
            onChanged: (v) => setLocal(() => activo = v),
          ),
      ]),
      ok: p == null ? 'Crear' : 'Guardar',
    );
    if (!ok) return;
    final valorPrecio = double.tryParse(precio.text.replaceAll(',', '.').trim());
    final valorDias = mensual ? null : int.tryParse(dias.text.trim());
    if (nombre.text.trim().isEmpty || valorPrecio == null || valorPrecio < 0) {
      if (mounted) avisar(context, 'Escriba un nombre y un precio válido.', error: true);
      return;
    }
    if (!mensual && (valorDias == null || valorDias < 1 || valorDias > 366)) {
      if (mounted) avisar(context, 'La duración debe estar entre 1 y 366 días.', error: true);
      return;
    }
    final datos = {
      'nombre': nombre.text.trim(),
      'precio_por_persona': valorPrecio,
      'personas': personas,
      'dias': valorDias,
      'activo': activo,
    };
    try {
      if (p == null) {
        await db.from('planes').insert(datos);
      } else {
        await db.from('planes').update(datos).eq('id', p['id']);
      }
      if (mounted) avisar(context, 'Plan guardado.');
      _cargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editar(), icon: const Icon(Icons.add), label: const Text('Plan')),
      body: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView.separated(
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: _planes.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final p = _planes[i];
            final n = p['personas'] as int;
            final activo = p['activo'] == true;
            return ListTile(
              onTap: () => _editar(p),
              leading: CircleAvatar(
                backgroundColor: activo ? tntRojo : Colors.grey.shade800,
                child: Text('$n', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              title: Text(p['nombre'] as String,
                  style: activo ? null : const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey)),
              subtitle: Text('${bs(p['precio_por_persona'])}${n > 1 ? ' c/u · total ${bs(aNum(p['precio_por_persona']) * n)}' : ''}'
                  ' · ${duracionPlan(p['dias'])}${activo ? '' : ' · inactivo'}'),
              trailing: const Icon(Icons.edit),
            );
          },
        ),
      ),
    );
  }
}
