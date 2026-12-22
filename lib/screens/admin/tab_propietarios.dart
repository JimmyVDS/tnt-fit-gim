import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/db.dart';
import '../../core/tema.dart';
import '../../core/util.dart';
import '../../widgets/qr_cobro.dart';

/// Propietarios (el gimnasio y cada familiar que vende) y su QR de cobro.
/// Solo el administrador puede cambiar un QR: así nadie desvía pagos.
class TabPropietarios extends StatefulWidget {
  const TabPropietarios({super.key});
  @override
  State<TabPropietarios> createState() => _TabPropietariosState();
}

class _TabPropietariosState extends State<TabPropietarios> {
  List<Map<String, dynamic>> _lista = [];
  Map<String, int> _productos = {};
  String? _subiendo;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final r = await db.from('propietarios').select().order('es_gimnasio', ascending: false).order('activo', ascending: false).order('nombre');
      final p = await db.from('productos').select('propietario_id').eq('activo', true);
      final conteo = <String, int>{};
      for (final x in p) {
        conteo.update(x['propietario_id'] as String, (v) => v + 1, ifAbsent: () => 1);
      }
      if (mounted) {
        setState(() {
          _lista = List<Map<String, dynamic>>.from(r);
          _productos = conteo;
        });
      }
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  Future<void> _editar([Map<String, dynamic>? p]) async {
    final nombre = TextEditingController(text: p?['nombre'] ?? '');
    bool activo = (p?['activo'] as bool?) ?? true;
    final ok = await dialogoForm(
      context,
      p == null ? 'Nuevo familiar / propietario' : 'Editar propietario',
      (setLocal) => Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: nombre,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nombre completo'),
        ),
        if (p != null && p['es_gimnasio'] != true)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Activo (vende productos)'),
            subtitle: const Text('Si lo desactiva, sus productos ya no se pueden vender.'),
            value: activo,
            onChanged: (v) => setLocal(() => activo = v),
          ),
      ]),
      ok: p == null ? 'Crear' : 'Guardar',
    );
    if (!ok) return;
    if (nombre.text.trim().isEmpty) {
      if (mounted) avisar(context, 'Escriba el nombre.', error: true);
      return;
    }
    try {
      if (p == null) {
        await db.from('propietarios').insert({'nombre': nombre.text.trim()});
      } else {
        await db.from('propietarios').update({'nombre': nombre.text.trim(), 'activo': activo}).eq('id', p['id']);
      }
      if (mounted) avisar(context, 'Propietario guardado.');
      _cargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  Future<void> _subirQr(Map<String, dynamic> p) async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 90);
    if (img == null) return;
    if (!mounted) return;
    final seguro = await confirmar(context, 'Cambiar QR de cobro',
        'Desde ahora los pagos QR de ${p['nombre']} se cobrarán con esta imagen. ¿Continuar?', ok: 'Cambiar');
    if (!seguro) return;
    setState(() => _subiendo = p['id'] as String);
    try {
      final bytes = await img.readAsBytes();
      final ext = img.name.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
      final ruta = '${p['id']}/${DateTime.now().millisecondsSinceEpoch}.$ext';
      await db.storage.from('qr-cobro').uploadBinary(
            ruta,
            bytes,
            fileOptions: FileOptions(contentType: ext == 'png' ? 'image/png' : 'image/jpeg', upsert: true),
          );
      final anterior = p['qr_path'] as String?;
      await db.from('propietarios').update({'qr_path': ruta}).eq('id', p['id']);
      if (anterior != null && anterior.isNotEmpty && anterior != ruta) {
        try {
          await db.storage.from('qr-cobro').remove([anterior]);
        } catch (_) {}
      }
      if (mounted) avisar(context, 'QR de ${p['nombre']} actualizado.');
      await _cargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
    if (mounted) setState(() => _subiendo = null);
  }

  void _verQr(Map<String, dynamic> p) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        content: QrCobro(qrPath: p['qr_path'] as String?, propietario: p['nombre'] as String),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cerrar'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editar(), icon: const Icon(Icons.person_add), label: const Text('Familiar')),
      body: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 88), children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text('Cada propietario cobra con su propio QR. "Gimnasio TNT" cobra las mensualidades. '
                'Solo el administrador puede cambiar estos QR.'),
          ),
          for (final p in _lista)
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(p['es_gimnasio'] == true ? Icons.fitness_center : Icons.person,
                        color: p['activo'] == true ? tntRojo : Colors.grey),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p['nombre'] as String, style: tema.textTheme.titleMedium),
                        Text(
                          [
                            p['es_gimnasio'] == true
                                ? 'Mensualidades y sesiones'
                                : '${_productos[p['id']] ?? 0} producto(s)',
                            if (p['activo'] != true) 'inactivo',
                            if ((p['qr_path'] ?? '').toString().isEmpty) 'sin QR',
                          ].join(' · '),
                          style: tema.textTheme.bodySmall,
                        ),
                      ]),
                    ),
                    IconButton(tooltip: 'Editar', icon: const Icon(Icons.edit), onPressed: () => _editar(p)),
                  ]),
                  const SizedBox(height: 4),
                  Wrap(spacing: 8, children: [
                    if (_subiendo == p['id'])
                      const Padding(
                          padding: EdgeInsets.all(8),
                          child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)))
                    else
                      FilledButton.tonalIcon(
                        onPressed: () => _subirQr(p),
                        icon: const Icon(Icons.qr_code_2),
                        label: Text((p['qr_path'] ?? '').toString().isEmpty ? 'Subir QR' : 'Cambiar QR'),
                      ),
                    if ((p['qr_path'] ?? '').toString().isNotEmpty)
                      TextButton.icon(onPressed: () => _verQr(p), icon: const Icon(Icons.visibility), label: const Text('Ver QR')),
                  ]),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}
