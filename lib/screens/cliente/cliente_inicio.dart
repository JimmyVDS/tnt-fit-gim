import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/db.dart';
import '../../core/tema.dart';
import '../../core/util.dart';
import '../../widgets/aforo_chip.dart';
import '../../widgets/boton_salir.dart';
import '../../widgets/estado_membresia.dart';

/// Inicio del cliente: credencial digital, estado de la mensualidad y rutina.
class ClienteInicio extends StatefulWidget {
  const ClienteInicio({super.key, required this.perfil});
  final Map<String, dynamic> perfil;
  @override
  State<ClienteInicio> createState() => _ClienteInicioState();
}

class _ClienteInicioState extends State<ClienteInicio> {
  late Future<Map<String, dynamic>?> _datos = _cargar();

  Future<Map<String, dynamic>?> _cargar() async {
    final cliente = await db.from('v_clientes_estado').select().eq('perfil_id', db.auth.currentUser!.id).maybeSingle();
    if (cliente == null) return null;
    // Con la mensualidad vencida no se consultan rutinas (la base de datos tampoco las entrega)
    if (cliente['vigente'] != true) return {'cliente': cliente, 'rutina': null};
    final rutina = await db
        .from('rutinas')
        .select('nombre, rutina_ejercicios(orden, series, repeticiones, carga_kg, ejercicios(nombre, maquina))')
        .eq('cliente_id', cliente['id'])
        .eq('activa', true)
        .order('creado_en', ascending: false)
        .limit(1)
        .maybeSingle();
    return {'cliente': cliente, 'rutina': rutina};
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mi gimnasio TNT'), actions: const [AforoChip(), BotonSalir()]),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _datos,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text(mensajeError(snap.error!)));
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (snap.data == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Su cuenta todavía no está vinculada a una ficha de cliente. '
                    'Pida en recepción que la vinculen.', textAlign: TextAlign.center),
              ),
            );
          }
          final c = snap.data!['cliente'] as Map<String, dynamic>;
          final alDia = c['vigente'] == true;
          final rutina = snap.data!['rutina'] as Map<String, dynamic>?;
          final ejercicios = List<Map<String, dynamic>>.from((rutina?['rutina_ejercicios'] as List?) ?? [])
            ..sort((a, b) => (a['orden'] as int).compareTo(b['orden'] as int));
          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _datos = _cargar();
              });
              await _datos;
            },
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(children: [
                    Text('${c['nombre']} ${c['apellido']}', style: tema.textTheme.titleLarge),
                    const SizedBox(height: 12),
                    if (alDia) ...[
                      QrImageView(data: c['codigo_qr'] as String, size: 220, backgroundColor: Colors.white),
                      const SizedBox(height: 8),
                      const Text('Muestre este código en recepción al entrar y al salir', textAlign: TextAlign.center),
                    ] else ...[
                      const Icon(Icons.qr_code_2, size: 120, color: Colors.white12),
                      const SizedBox(height: 8),
                      const Text('Su QR de ingreso está desactivado porque la mensualidad venció.\n'
                          'Renueve en recepción para volver a usarlo.',
                          textAlign: TextAlign.center, style: TextStyle(color: colorVencido, fontWeight: FontWeight.w600)),
                    ],
                    const SizedBox(height: 12),
                    EstadoMembresia(vigente: c['vigente'] == true, fechaFin: c['fecha_fin'], diasRestantes: c['dias_restantes']),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              Text('Mi rutina', style: tema.textTheme.titleLarge),
              if (!alDia)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.lock, color: colorVencido),
                    title: Text('Rutinas bloqueadas'),
                    subtitle: Text('Las rutinas y el seguimiento del entrenador están disponibles para clientes al día.'),
                  ),
                )
              else if (rutina == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Todavía no tiene una rutina asignada. Consulte al entrenador.'),
                )
              else ...[
                Text(rutina['nombre'] as String, style: tema.textTheme.titleMedium),
                for (final e in ejercicios)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(child: Text('${e['orden']}')),
                    title: Text(e['ejercicios']['nombre'] as String),
                    subtitle: Text('${e['series'] ?? '-'} series × ${e['repeticiones'] ?? '-'} rep.'
                        '${e['carga_kg'] != null ? ' · ${e['carga_kg']} kg' : ''}'),
                  ),
              ],
            ]),
          );
        },
      ),
    );
  }
}
