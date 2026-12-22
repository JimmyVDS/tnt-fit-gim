import 'dart:async';

import 'package:flutter/material.dart';

import '../core/db.dart';
import '../core/tema.dart';
import '../core/util.dart';

/// Aforo en vivo en la barra superior. Todos ven cuántas personas hay;
/// solo el administrador puede tocarlo para ver quiénes son.
class AforoChip extends StatefulWidget {
  const AforoChip({super.key, this.esAdmin = false});
  final bool esAdmin;
  @override
  State<AforoChip> createState() => _AforoChipState();
}

class _AforoChipState extends State<AforoChip> {
  int? _n;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _cargar();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _cargar());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final r = await db.rpc('aforo_actual');
      if (mounted) setState(() => _n = (r as num).toInt());
    } catch (_) {/* sin conexión: se intenta de nuevo en 30 s */}
  }

  Future<void> _verQuienes() async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: FutureBuilder(
          future: db.rpc('aforo_detalle'),
          builder: (c, snap) {
            if (snap.hasError) {
              return Padding(padding: const EdgeInsets.all(24), child: Text(mensajeError(snap.error!)));
            }
            if (!snap.hasData) {
              return const SizedBox(height: 160, child: Center(child: CircularProgressIndicator()));
            }
            final lista = List<Map<String, dynamic>>.from(snap.data as List);
            return ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
              Text('En el gimnasio ahora: ${lista.length}', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              const Text('Salen al escanear su QR otra vez o automáticamente a las 3 horas.'),
              const SizedBox(height: 8),
              if (lista.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('No hay nadie registrado.')),
              for (final p in lista)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person, color: tntRojo),
                  title: Text('${p['cliente']}'),
                  subtitle: Text('Ingresó a las ${hora(p['ingreso'])} · registró ${p['registrado_por'] ?? '—'}'),
                ),
            ]);
          },
        ),
      ),
    );
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ActionChip(
        tooltip: widget.esAdmin ? 'Ver quiénes están en el gimnasio' : 'Personas en el gimnasio',
        avatar: const Icon(Icons.groups, size: 18, color: Colors.white),
        label: Text(_n == null ? '–' : '$_n', style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
        backgroundColor: tntRojo,
        side: BorderSide.none,
        visualDensity: VisualDensity.compact,
        onPressed: widget.esAdmin ? _verQuienes : _cargar,
      ),
    );
  }
}
