import 'package:flutter/material.dart';
import '../core/db.dart';

class BotonSalir extends StatelessWidget {
  const BotonSalir({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Cerrar sesión',
      icon: const Icon(Icons.logout),
      onPressed: () async {
        Navigator.of(context).popUntil((r) => r.isFirst);
        await db.auth.signOut();
      },
    );
  }
}
