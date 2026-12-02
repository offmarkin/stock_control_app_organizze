import 'package:flutter/material.dart';

/// Tema do aplicativo: verde escuro `#14532D` e verde médio `#22C55E`.
///
/// Evitamos propriedades de tema que mudaram de tipo entre versões do Flutter
/// (CardTheme, InputDecorationTheme...). Os campos usam [AppTheme.input] e os
/// cards usam [AppTheme.cardShape], assim o projeto compila em qualquer versão.
class AppTheme {
  AppTheme._();

  static const Color verdeEscuro = Color(0xFF14532D);
  static const Color verdeMedio = Color(0xFF22C55E);
  static const Color fundo = Color(0xFFF4F7F5);

  // Cores semânticas (badges). Fundos claros escritos em hexadecimal para
  // não depender de `withOpacity`/`withValues`.
  static const Color perigo = Color(0xFFDC2626);
  static const Color perigoFundo = Color(0xFFFEE2E2);
  static const Color alerta = Color(0xFFEA580C);
  static const Color alertaFundo = Color(0xFFFFEDD5);
  static const Color sucesso = Color(0xFF15803D);
  static const Color sucessoFundo = Color(0xFFDCFCE7);
  static const Color neutro = Color(0xFF475569);
  static const Color neutroFundo = Color(0xFFE2E8F0);

  static final ShapeBorder cardShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
    side: const BorderSide(color: Color(0xFFE2E8F0)),
  );

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: verdeMedio,
      brightness: Brightness.light,
    ).copyWith(
      primary: verdeEscuro,
      onPrimary: Colors.white,
      secondary: verdeMedio,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: fundo,
      appBarTheme: const AppBarTheme(
        backgroundColor: verdeEscuro,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: verdeEscuro,
        foregroundColor: Colors.white,
      ),
    );
  }

  /// Decoração padrão dos campos de formulário.
  static InputDecoration input(
      String label, {
        String? hint,
        Widget? prefixIcon,
        Widget? suffixIcon,
        String? helper,
      }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      helperMaxLines: 3,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: verdeEscuro, width: 2),
      ),
    );
  }
}