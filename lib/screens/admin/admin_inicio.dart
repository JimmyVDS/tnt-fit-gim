import 'package:flutter/material.dart';

import '../../widgets/aforo_chip.dart';
import '../../widgets/boton_salir.dart';
import 'tab_planes.dart';
import 'tab_productos.dart';
import 'tab_propietarios.dart';
import 'tab_reportes.dart';
import 'tab_usuarios.dart';

/// Panel del administrador. Solo él puede cambiar productos, precios,
/// QR de cobro, planes y usuarios (lo controla la base de datos con RLS + 2FA).
class AdminInicio extends StatelessWidget {
  const AdminInicio({super.key, required this.perfil});
  final Map<String, dynamic> perfil;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Admin · ${perfil['nombre']}', overflow: TextOverflow.ellipsis),
          actions: const [AforoChip(esAdmin: true), BotonSalir()],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(icon: Icon(Icons.bar_chart), text: 'Reportes'),
              Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Productos'),
              Tab(icon: Icon(Icons.storefront_outlined), text: 'Propietarios'),
              Tab(icon: Icon(Icons.card_membership), text: 'Planes'),
              Tab(icon: Icon(Icons.manage_accounts_outlined), text: 'Usuarios'),
            ],
          ),
        ),
        body: TabBarView(children: [
          const TabReportes(),
          const TabProductos(),
          const TabPropietarios(),
          const TabPlanes(),
          TabUsuarios(miId: perfil['id'] as String),
        ]),
      ),
    );
  }
}
