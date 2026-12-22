import 'package:flutter/material.dart';
import '../core/tema.dart';
import '../core/util.dart';

/// Etiqueta verde (vigente) o roja (vencida / sin mensualidad).
class EstadoMembresia extends StatelessWidget {
  const EstadoMembresia({super.key, required this.vigente, this.fechaFin, this.diasRestantes});
  final bool vigente;
  final dynamic fechaFin;
  final dynamic diasRestantes;

  @override
  Widget build(BuildContext context) {
    final color = vigente ? colorVigente : colorVencido;
    final texto = fechaFin == null
        ? 'Sin mensualidad'
        : vigente
            ? 'Vigente hasta ${fecha(fechaFin)} (${diasRestantes ?? 0} días)'
            : 'Vencida el ${fecha(fechaFin)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(texto, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
    );
  }
}
