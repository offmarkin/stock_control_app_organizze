
import 'package:flutter/material.dart';

class LoginBackground extends StatelessWidget {
  final Widget child;

  const LoginBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _LoginBackgroundPainter(),
      child: SizedBox.expand(
        child: child,
      ),
    );
  }
}

class _LoginBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Fundo claro com degradê
    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFFFFFFF),
          Color(0xFFF5F7F6),
          Color(0xFFEAF0ED),
        ],
      ).createShader(
        Rect.fromLTWH(0, 0, w, h),
      );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      background,
    );

    // Faixa diagonal discreta
    final faixa = Path()
      ..moveTo(w * 0.85, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.18)
      ..lineTo(0, h * 0.66)
      ..lineTo(0, h * 0.48)
      ..close();

    canvas.drawPath(
      faixa,
      Paint()..color = const Color(0xFFE5EDE9)
          .withOpacity(0.35),
    );

    // Forma verde no canto superior esquerdo
    final superior = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.36, 0)
      ..lineTo(w * 0.09, h * 0.105)
      ..quadraticBezierTo(
        w * 0.06, h * 0.12,
        0, h * 0.12,
      )
      ..close();

    canvas.drawPath(
      superior,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF064E35),
            Color(0xFF478873),
          ],
        ).createShader(
          Rect.fromLTWH(0, 0, w * 0.4, h * 0.2),
        ),
    );

    // Contorno superior
    final linhaSuperior = Path()
      ..moveTo(0, h * 0.17)
      ..lineTo(w * 0.06, h * 0.17)
      ..quadraticBezierTo(
        w * 0.10, h * 0.17,
        w * 0.14, h * 0.15,
      )
      ..lineTo(w * 0.40, 0);

    final contorno = Paint()
      ..color = const Color(0xFF075438)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(linhaSuperior, contorno);

    // Camada verde clara inferior
    final camadaInferior = Path()
      ..moveTo(w * 0.30, h)
      ..lineTo(w * 0.87, h * 0.86)
      ..quadraticBezierTo(
        w * 0.91, h * 0.84,
        w * 0.96, h * 0.84,
      )
      ..lineTo(w, h * 0.84)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(
      camadaInferior,
      Paint()..color = const Color(0xFFC9DCD3),
    );

    // Forma verde no canto inferior direito
    final inferior = Path()
      ..moveTo(w * 0.65, h)
      ..lineTo(w, h * 0.89)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(
      inferior,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF478873),
            Color(0xFF064E35),
          ],
        ).createShader(
          Rect.fromLTWH(0, h * 0.8, w, h * 0.2),
        ),
    );

    // Contorno inferior
    final linhaInferior = Path()
      ..moveTo(w, h * 0.77)
      ..lineTo(w * 0.73, h * 0.92)
      ..quadraticBezierTo(
        w * 0.70, h * 0.94,
        w * 0.74, h * 0.96,
      )
      ..lineTo(w * 0.82, h);

    canvas.drawPath(linhaInferior, contorno);
  }

  @override
  bool shouldRepaint(
    covariant CustomPainter oldDelegate,
  ) => false;
}
