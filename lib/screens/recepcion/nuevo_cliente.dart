import 'package:flutter/material.dart';

import '../../core/db.dart';
import '../../core/usuarios.dart';
import '../../core/util.dart';
import 'registrar_membresia.dart';

class NuevoCliente extends StatefulWidget {
  const NuevoCliente({super.key});
  @override
  State<NuevoCliente> createState() => _NuevoClienteState();
}

class _NuevoClienteState extends State<NuevoCliente> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apellido = TextEditingController();
  final _ci = TextEditingController();
  final _telefono = TextEditingController();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool _crearCuenta = false;
  bool _guardando = false;

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      final nuevo = await db.from('clientes').insert({
        'nombre': _nombre.text.trim(),
        'apellido': _apellido.text.trim(),
        'ci': _ci.text.trim().isEmpty ? null : _ci.text.trim(),
        'telefono': _telefono.text.trim().isEmpty ? null : _telefono.text.trim(),
        'creado_por': db.auth.currentUser!.id,
      }).select().single();
      if (_crearCuenta) {
        try {
          await gestionarUsuarios({
            'accion': 'crear',
            'rol': 'cliente',
            'nombre': '${_nombre.text.trim()} ${_apellido.text.trim()}',
            'email': _correo.text.trim(),
            'password': _clave.text,
            'cliente_id': nuevo['id'],
          });
        } catch (e) {
          if (mounted) avisar(context, 'Cliente guardado, pero su cuenta no se creó: ${mensajeError(e)}', error: true);
        }
      }
      if (!mounted) return;
      avisar(context, 'Cliente registrado. Ahora elija su plan.');
      await Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => RegistrarMembresia(clientePrincipal: nuevo)));
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
      if (mounted) setState(() => _guardando = false);
    }
  }

  String? _obligatorio(String? v) => (v == null || v.trim().isEmpty) ? 'Campo obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo cliente')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(controller: _nombre, decoration: const InputDecoration(labelText: 'Nombre'),
              textCapitalization: TextCapitalization.words, validator: _obligatorio),
          const SizedBox(height: 12),
          TextFormField(controller: _apellido, decoration: const InputDecoration(labelText: 'Apellido'),
              textCapitalization: TextCapitalization.words, validator: _obligatorio),
          const SizedBox(height: 12),
          TextFormField(controller: _ci, decoration: const InputDecoration(labelText: 'CI (opcional)')),
          const SizedBox(height: 12),
          TextFormField(controller: _telefono, keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Teléfono (opcional)')),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Crear su cuenta en la app'),
            subtitle: const Text('Para que vea su QR de ingreso, su vencimiento y su rutina'),
            value: _crearCuenta,
            onChanged: (v) => setState(() => _crearCuenta = v),
          ),
          if (_crearCuenta) ...[
            TextFormField(
              controller: _correo,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo del cliente'),
              validator: (v) => (v == null || !v.contains('@')) ? 'Correo no válido' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _clave,
              decoration: const InputDecoration(labelText: 'Contraseña inicial', helperText: 'Mínimo 8 caracteres'),
              validator: (v) => (v == null || v.length < 8) ? 'Mínimo 8 caracteres' : null,
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(onPressed: _guardando ? null : _guardar, child: const Text('Guardar y elegir plan')),
        ]),
      ),
    );
  }
}
