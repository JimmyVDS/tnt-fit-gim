import 'package:flutter/material.dart';

import '../../core/db.dart';
import '../../core/tema.dart';
import '../../core/usuarios.dart';
import '../../core/util.dart';

/// Usuarios del sistema: crear, cambiar rol, cambiar contraseña, quitar 2FA,
/// desactivar y reactivar. Todo pasa por la función segura del servidor.
class TabUsuarios extends StatefulWidget {
  const TabUsuarios({super.key, required this.miId});
  final String miId;
  @override
  State<TabUsuarios> createState() => _TabUsuariosState();
}

class _TabUsuariosState extends State<TabUsuarios> {
  List<Map<String, dynamic>> _usuarios = [];
  bool _verClientes = false;
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      var q = db.from('perfiles').select();
      if (!_verClientes) q = q.neq('rol', 'cliente');
      final r = await q.order('activo', ascending: false).order('rol').order('nombre');
      if (mounted) setState(() => _usuarios = List<Map<String, dynamic>>.from(r));
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  Future<void> _ejecutar(Map<String, dynamic> datos, String exito) async {
    setState(() => _ocupado = true);
    try {
      await gestionarUsuarios(datos);
      if (mounted) avisar(context, exito);
      await _cargar();
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
    if (mounted) setState(() => _ocupado = false);
  }

  Future<void> _nuevo() async {
    final nombre = TextEditingController();
    final correo = TextEditingController();
    final clave = TextEditingController();
    String rol = 'recepcion';
    final ok = await dialogoForm(
      context,
      'Nuevo usuario',
      (setLocal) => Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
            controller: nombre,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nombre completo')),
        const SizedBox(height: 8),
        TextField(
            controller: correo,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Correo')),
        const SizedBox(height: 8),
        TextField(
            controller: clave,
            decoration: const InputDecoration(labelText: 'Contraseña inicial', helperText: 'Mínimo 8 caracteres')),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: rol,
          decoration: const InputDecoration(labelText: 'Rol'),
          items: [for (final e in rolesUsuario.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => setLocal(() => rol = v ?? rol),
        ),
      ]),
      ok: 'Crear',
    );
    if (!ok) return;
    await _ejecutar({
      'accion': 'crear',
      'nombre': nombre.text.trim(),
      'email': correo.text.trim(),
      'password': clave.text,
      'rol': rol,
    }, 'Usuario creado. Entregue el correo y la contraseña a la persona.');
  }

  Future<void> _opciones(Map<String, dynamic> u) async {
    final soyYo = u['id'] == widget.miId;
    final activo = u['activo'] == true;
    final accion = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            title: Text('${u['nombre']}', style: Theme.of(context).textTheme.titleLarge),
            subtitle: Text('${u['email'] ?? ''} · ${rolesUsuario[u['rol']] ?? u['rol']}'),
          ),
          if (!soyYo)
            ListTile(leading: const Icon(Icons.badge), title: const Text('Cambiar rol'), onTap: () => Navigator.pop(c, 'rol')),
          ListTile(leading: const Icon(Icons.password), title: const Text('Cambiar contraseña'), onTap: () => Navigator.pop(c, 'clave')),
          ListTile(
              leading: const Icon(Icons.phonelink_erase),
              title: const Text('Quitar verificación 2FA'),
              subtitle: const Text('Si perdió o cambió de celular'),
              onTap: () => Navigator.pop(c, '2fa')),
          if (!soyYo)
            ListTile(
              leading: Icon(activo ? Icons.block : Icons.check_circle, color: activo ? colorVencido : colorVigente),
              title: Text(activo ? 'Desactivar (quitar acceso)' : 'Reactivar'),
              onTap: () => Navigator.pop(c, activo ? 'desactivar' : 'reactivar'),
            ),
        ]),
      ),
    );
    if (accion == null || !mounted) return;
    final id = u['id'];

    switch (accion) {
      case 'rol':
        String rol = u['rol'] as String;
        final ok = await dialogoForm(
          context,
          'Rol de ${u['nombre']}',
          (setLocal) => RadioGroup<String>(
            groupValue: rol,
            onChanged: (v) => setLocal(() => rol = v ?? rol),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final e in rolesUsuario.entries) RadioListTile<String>(value: e.key, title: Text(e.value)),
            ]),
          ),
        );
        if (ok) await _ejecutar({'accion': 'cambiar_rol', 'user_id': id, 'rol': rol}, 'Rol actualizado.');
      case 'clave':
        final clave = TextEditingController();
        final ok = await dialogoForm(
          context,
          'Nueva contraseña',
          (_) => TextField(
              controller: clave,
              decoration: const InputDecoration(labelText: 'Contraseña nueva', helperText: 'Mínimo 8 caracteres')),
        );
        if (ok) await _ejecutar({'accion': 'cambiar_clave', 'user_id': id, 'password': clave.text}, 'Contraseña cambiada.');
      case '2fa':
        if (await confirmar(context, 'Quitar 2FA',
            'La próxima vez que ${u['nombre']} inicie sesión deberá configurar la verificación de nuevo.')) {
          await _ejecutar({'accion': 'quitar_2fa', 'user_id': id}, 'Verificación quitada.');
        }
      case 'desactivar':
        if (await confirmar(context, 'Desactivar usuario',
            '${u['nombre']} ya no podrá entrar a la app. Su historial de ventas se conserva.', ok: 'Desactivar')) {
          await _ejecutar({'accion': 'desactivar', 'user_id': id}, 'Usuario desactivado.');
        }
      case 'reactivar':
        await _ejecutar({'accion': 'reactivar', 'user_id': id}, 'Usuario reactivado.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
          onPressed: _ocupado ? null : _nuevo, icon: const Icon(Icons.person_add), label: const Text('Usuario')),
      body: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView(padding: const EdgeInsets.only(bottom: 88), children: [
          if (_ocupado) const LinearProgressIndicator(),
          SwitchListTile(
            title: const Text('Mostrar también clientes'),
            value: _verClientes,
            onChanged: (v) {
              setState(() => _verClientes = v);
              _cargar();
            },
          ),
          const Divider(height: 1),
          for (final u in _usuarios)
            ListTile(
              onTap: _ocupado ? null : () => _opciones(u),
              leading: CircleAvatar(
                backgroundColor: u['activo'] == true ? tntRojo : Colors.grey.shade800,
                child: Icon(
                  switch (u['rol']) {
                    'administrador' => Icons.admin_panel_settings,
                    'recepcion' => Icons.point_of_sale,
                    'entrenador' => Icons.sports_gymnastics,
                    _ => Icons.person,
                  },
                  color: Colors.white,
                ),
              ),
              title: Text('${u['nombre']}${u['id'] == widget.miId ? ' (yo)' : ''}',
                  style: u['activo'] == true ? null : const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey)),
              subtitle: Text('${rolesUsuario[u['rol']] ?? u['rol']} · ${u['email'] ?? ''}${u['activo'] == true ? '' : ' · desactivado'}'),
              trailing: const Icon(Icons.more_vert),
            ),
        ]),
      ),
    );
  }
}
