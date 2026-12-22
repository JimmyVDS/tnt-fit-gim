import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/db.dart';
import '../core/util.dart';

/// Datos opcionales de un cobro: una descripción libre y la foto del comprobante.
class ExtrasCobro {
  final descripcion = TextEditingController();
  XFile? foto;

  String? get textoDescripcion => descripcion.text.trim().isEmpty ? null : descripcion.text.trim();

  /// Sube la foto (si hay) a la carpeta del recepcionista y devuelve su ruta.
  Future<String?> subirFoto() async {
    if (foto == null) return null;
    final ruta = '${db.auth.currentUser!.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await db.storage.from('comprobantes').uploadBinary(
          ruta,
          await foto!.readAsBytes(),
          fileOptions: FileOptions(contentType: 'image/jpeg'),
        );
    return ruta;
  }

  void dispose() => descripcion.dispose();
}

class FormularioExtrasCobro extends StatefulWidget {
  const FormularioExtrasCobro({super.key, required this.datos});
  final ExtrasCobro datos;
  @override
  State<FormularioExtrasCobro> createState() => _FormularioExtrasCobroState();
}

class _FormularioExtrasCobroState extends State<FormularioExtrasCobro> {
  Future<void> _tomarFoto() async {
    try {
      final f = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 1280, imageQuality: 70);
      if (f != null) setState(() => widget.datos.foto = f);
    } catch (e) {
      if (mounted) avisar(context, 'No se pudo abrir la cámara.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final foto = widget.datos.foto;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        controller: widget.datos.descripcion,
        maxLines: 2,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Descripción (opcional)',
          hintText: 'Ej.: pagó con el QR de su hermano, quedó debiendo Bs 2…',
        ),
      ),
      const SizedBox(height: 8),
      if (foto == null)
        OutlinedButton.icon(
          onPressed: _tomarFoto,
          icon: const Icon(Icons.photo_camera),
          label: const Text('Foto del comprobante (opcional)'),
        )
      else
        Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(File(foto.path), width: 90, height: 90, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          const Expanded(child: Text('Foto lista. Se guardará con la venta.')),
          IconButton(tooltip: 'Tomar otra', onPressed: _tomarFoto, icon: const Icon(Icons.refresh)),
          IconButton(
              tooltip: 'Quitar foto',
              onPressed: () => setState(() => widget.datos.foto = null),
              icon: const Icon(Icons.delete_outline)),
        ]),
    ]);
  }
}
