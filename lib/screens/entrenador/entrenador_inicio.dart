import 'package:flutter/material.dart';
import '../../widgets/aforo_chip.dart';
import '../../widgets/boton_salir.dart';

/// Módulo de entrenamiento: se desarrolla en el sprint de rutinas y sesiones.
class EntrenadorInicio extends StatelessWidget {
  const EntrenadorInicio({super.key, required this.perfil});
  final Map<String, dynamic> perfil;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text('Entrenador · ${perfil['nombre']}', overflow: TextOverflow.ellipsis),
          actions: const [AforoChip(), BotonSalir()]),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Aquí el entrenador podrá buscar clientes, asignar rutinas y registrar sesiones. '
              'Este módulo se construye en el siguiente sprint.', textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
