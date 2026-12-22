import 'package:flutter/material.dart';
import '../core/util.dart';

/// Forma de pago: todo en efectivo, todo por QR o mixto.
/// Devuelve la lista de pagos lista para enviar a la base de datos.
class FormularioPago extends StatefulWidget {
  const FormularioPago({super.key, required this.total, required this.onCambio});
  final double total;

  /// pagos: [{"medio": "efectivo", "monto": 10}, {"medio": "qr", "monto": 5, "referencia": ""}]
  final void Function(List<Map<String, dynamic>> pagos, bool valido, double montoQr) onCambio;

  @override
  State<FormularioPago> createState() => _FormularioPagoState();
}

enum _Modo { efectivo, qr, mixto }

class _FormularioPagoState extends State<FormularioPago> {
  _Modo _modo = _Modo.efectivo;
  final _efectivoMixto = TextEditingController();
  final _recibido = TextEditingController();
  final _referencia = TextEditingController();

  double get _efectivo => switch (_modo) {
        _Modo.efectivo => widget.total,
        _Modo.qr => 0,
        _Modo.mixto => aNum(_efectivoMixto.text.replaceAll(',', '.')),
      };
  double get _qr => (widget.total - _efectivo).clamp(0, double.infinity).toDouble();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _notificar());
  }

  @override
  void didUpdateWidget(covariant FormularioPago oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.total != widget.total) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _notificar());
    }
  }

  void _notificar() {
    final ef = _efectivo;
    final valido = ef >= 0 && ef <= widget.total + 0.001 && widget.total > 0;
    final pagos = <Map<String, dynamic>>[
      if (ef > 0) {'medio': 'efectivo', 'monto': double.parse(ef.toStringAsFixed(2))},
      if (_qr > 0)
        {'medio': 'qr', 'monto': double.parse(_qr.toStringAsFixed(2)), 'referencia': _referencia.text.trim()},
    ];
    widget.onCambio(pagos, valido, _qr);
  }

  @override
  Widget build(BuildContext context) {
    final cambio = aNum(_recibido.text.replaceAll(',', '.')) - _efectivo;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SegmentedButton<_Modo>(
        segments: const [
          ButtonSegment(value: _Modo.efectivo, label: Text('Efectivo'), icon: Icon(Icons.payments)),
          ButtonSegment(value: _Modo.qr, label: Text('QR'), icon: Icon(Icons.qr_code)),
          ButtonSegment(value: _Modo.mixto, label: Text('Mixto'), icon: Icon(Icons.call_split)),
        ],
        selected: {_modo},
        onSelectionChanged: (s) => setState(() {
          _modo = s.first;
          _notificar();
        }),
      ),
      const SizedBox(height: 12),
      if (_modo == _Modo.mixto) ...[
        TextField(
          controller: _efectivoMixto,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Monto en efectivo (Bs)'),
          onChanged: (_) => setState(_notificar),
        ),
        const SizedBox(height: 8),
      ],
      if (_efectivo > 0)
        TextField(
          controller: _recibido,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Efectivo recibido (opcional)',
            helperText: aNum(_recibido.text) > 0 && cambio >= 0 ? 'Cambio a entregar: ${bs(cambio)}' : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
      if (_qr > 0) ...[
        const SizedBox(height: 8),
        TextField(
          controller: _referencia,
          decoration: const InputDecoration(labelText: 'N.° de comprobante QR (opcional)'),
          onChanged: (_) => _notificar(),
        ),
      ],
      const SizedBox(height: 12),
      Text('Efectivo: ${bs(_efectivo)}    QR: ${bs(_qr)}',
          style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
      if (_efectivo > widget.total + 0.001)
        Text('El efectivo no puede superar el total.',
            style: TextStyle(color: Theme.of(context).colorScheme.error), textAlign: TextAlign.center),
    ]);
  }
}
