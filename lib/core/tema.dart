import 'package:flutter/material.dart';

/// Identidad del Gimnasio TNT: rojo y negro.
/// Verde y rojo claro se usan solo para estados (al día / vencido).
const tntRojo = Color(0xFFE10600);
const tntRojoOscuro = Color(0xFF8E0000);
const tntNegro = Color(0xFF0B0B0D);
const tntGris = Color(0xFF17171B);
const tntTarjeta = Color(0xFF1D1D22);
const colorPrincipal = tntRojo;
const colorVigente = Color(0xFF34C759);
const colorVencido = Color(0xFFFF5A5A);

ThemeData temaTntFit() {
  final esquema = ColorScheme.fromSeed(seedColor: tntRojo, brightness: Brightness.dark).copyWith(
    primary: tntRojo,
    onPrimary: Colors.white,
    primaryContainer: tntRojoOscuro,
    onPrimaryContainer: Colors.white,
    secondary: const Color(0xFFFF6B4A),
    secondaryContainer: const Color(0xFF4A1210),
    onSecondaryContainer: Colors.white,
    surface: tntGris,
    onSurface: Colors.white,
    error: const Color(0xFFFF5252),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: esquema,
    scaffoldBackgroundColor: tntNegro,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: 0.4, color: Colors.white),
      shape: Border(bottom: BorderSide(color: tntRojo, width: 2)),
    ),
    cardTheme: CardThemeData(
      color: tntTarjeta,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0x40E10600)),
      ),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: tntTarjeta, surfaceTintColor: Colors.transparent),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: tntTarjeta, surfaceTintColor: Colors.transparent),
    tabBarTheme: const TabBarThemeData(
      indicatorColor: tntRojo,
      labelColor: Colors.white,
      unselectedLabelColor: Colors.white60,
      dividerColor: Colors.transparent,
    ),
    chipTheme: ChipThemeData(
      selectedColor: tntRojo.withValues(alpha: 0.35),
      side: const BorderSide(color: Color(0x55E10600)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: tntRojo, foregroundColor: Colors.white),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: tntRojo, width: 2)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: tntRojo,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 52),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: Colors.white,
        side: const BorderSide(color: tntRojo),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

/// Logo oficial del Gimnasio TNT (assets/images/logo_tnt.jpg).
/// Si la imagen no está, muestra el nombre en texto.
class LogoTnt extends StatelessWidget {
  const LogoTnt({super.key, this.alto = 230});
  final double alto;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.asset(
        'assets/images/logo_tnt.jpg',
        height: alto,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const _LogoTexto(),
      ),
    );
  }
}

class _LogoTexto extends StatelessWidget {
  const _LogoTexto();

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      ShaderMask(
        shaderCallback: (r) => const LinearGradient(
          colors: [Color(0xFFFF3B1F), tntRojo, tntRojoOscuro],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(r),
        child: const Text('TNT',
            style: TextStyle(fontSize: 84, height: 1, fontWeight: FontWeight.w900, letterSpacing: 6, color: Colors.white)),
      ),
      const Text('FITNESS GYM',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 4, color: Color(0xFFD9D9D9))),
      const SizedBox(height: 6),
      const Text('TU NUEVA TRIBU', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 2)),
    ]);
  }
}
