import 'package:flutter/material.dart';

/// Custom painted 3D-style financial wallet illustration
/// featuring a green leather wallet, cash banknotes, gold coins, and a growing green sprout.
class Wallet3DIllustration extends StatelessWidget {
  final double size;

  const Wallet3DIllustration({super.key, this.size = 90});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.15,
      height: size,
      child: CustomPaint(painter: _WalletPainter()),
    );
  }
}

class _WalletPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── 1. PLANT SPROUT (Behind coins & wallet on the right) ─────────
    final stemPaint = Paint()
      ..color = const Color(0xFF15803D)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final stemPath = Path();
    stemPath.moveTo(w * 0.85, h * 0.70);
    stemPath.quadraticBezierTo(w * 0.88, h * 0.40, w * 0.90, h * 0.15);
    canvas.drawPath(stemPath, stemPaint);

    // Leaves
    _drawLeaf(
      canvas,
      Offset(w * 0.90, h * 0.15),
      -0.4,
      18,
      10,
      const Color(0xFF22C55E),
    );
    _drawLeaf(
      canvas,
      Offset(w * 0.82, h * 0.28),
      -1.1,
      15,
      8,
      const Color(0xFF16A34A),
    );
    _drawLeaf(
      canvas,
      Offset(w * 0.92, h * 0.38),
      0.6,
      16,
      9,
      const Color(0xFF4ADE80),
    );

    // ── 2. BANKNOTES / CASH (Protruding from top of wallet) ─────────
    final billGradient = const LinearGradient(
      colors: [Color(0xFF86EFAC), Color(0xFF4ADE80), Color(0xFF22C55E)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    canvas.save();
    canvas.translate(w * 0.40, h * 0.22);
    canvas.rotate(-0.18);
    final billRect1 = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w * 0.38, height: h * 0.32),
      const Radius.circular(6),
    );
    final billPaint1 = Paint()
      ..shader = billGradient.createShader(billRect1.outerRect);
    canvas.drawRRect(billRect1, billPaint1);
    // Inner border of note
    final billBorderPaint = Paint()
      ..color = const Color(0xFF15803D).withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w * 0.32, height: h * 0.26),
        const Radius.circular(4),
      ),
      billBorderPaint,
    );
    canvas.restore();

    canvas.save();
    canvas.translate(w * 0.46, h * 0.18);
    canvas.rotate(0.08);
    final billRect2 = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w * 0.36, height: h * 0.30),
      const Radius.circular(6),
    );
    final billPaint2 = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFBBF7D0), Color(0xFF86EFAC)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(billRect2.outerRect);
    canvas.drawRRect(billRect2, billPaint2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w * 0.30, height: h * 0.24),
        const Radius.circular(4),
      ),
      billBorderPaint,
    );
    canvas.restore();

    // ── 3. GREEN LEATHER WALLET BODY ─────────────────────────────────
    final walletRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.05, h * 0.28, w * 0.65, h * 0.62),
      const Radius.circular(16),
    );

    // Drop shadow
    final shadowPaint = Paint()
      ..color = const Color(0xFF064E3B).withValues(alpha: 0.30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawRRect(walletRect.shift(const Offset(2, 6)), shadowPaint);

    // Wallet gradient fill
    final walletPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF15803D), Color(0xFF166534), Color(0xFF0F5132)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(walletRect.outerRect);
    canvas.drawRRect(walletRect, walletPaint);

    // Wallet top highlight
    final highlightPaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.white.withValues(alpha: 0.25), Colors.transparent],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(walletRect.outerRect);
    canvas.drawRRect(walletRect, highlightPaint);

    // Wallet flap / fold detail
    final flapPath = Path();
    flapPath.moveTo(w * 0.05, h * 0.50);
    flapPath.quadraticBezierTo(w * 0.38, h * 0.62, w * 0.70, h * 0.48);
    flapPath.lineTo(w * 0.70, h * 0.28);
    flapPath.lineTo(w * 0.05, h * 0.28);
    flapPath.close();

    final flapPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF1E8A4E), Color(0xFF15803D)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(walletRect.outerRect);
    canvas.drawPath(flapPath, flapPaint);

    // Golden wallet clasp / buckle
    final claspCenter = Offset(w * 0.38, h * 0.58);
    final claspShadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawCircle(claspCenter.translate(0, 1.5), 5.5, claspShadow);

    final claspPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFDE047), Color(0xFFF59E0B), Color(0xFFD97706)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: claspCenter, radius: 5));
    canvas.drawCircle(claspCenter, 5, claspPaint);

    // ── 4. GOLD COINS STACK (Front right of wallet) ──────────────────
    final coinGradients = const LinearGradient(
      colors: [Color(0xFFFEF08A), Color(0xFFFBBF24), Color(0xFFD97706)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    final coinWidth = w * 0.28;
    final coinHeight = h * 0.12;
    final coinX = w * 0.62;

    // Draw 3 stacked gold coins
    for (int i = 0; i < 3; i++) {
      final coinY = h * 0.68 - (i * (h * 0.09));
      final coinRect = Rect.fromCenter(
        center: Offset(coinX, coinY),
        width: coinWidth,
        height: coinHeight,
      );

      // Coin shadow
      canvas.drawOval(
        coinRect.shift(const Offset(0, 3)),
        Paint()
          ..color = const Color(0xFF78350F).withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );

      // Coin base
      final coinPaint = Paint()..shader = coinGradients.createShader(coinRect);
      canvas.drawOval(coinRect, coinPaint);

      // Inner coin rim
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(coinX, coinY),
          width: coinWidth * 0.82,
          height: coinHeight * 0.78,
        ),
        Paint()
          ..color = const Color(0xFFFEF08A).withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
  }

  void _drawLeaf(
    Canvas canvas,
    Offset center,
    double angle,
    double length,
    double width,
    Color color,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    final leafPath = Path();
    leafPath.moveTo(0, 0);
    leafPath.quadraticBezierTo(width, -length * 0.5, 0, -length);
    leafPath.quadraticBezierTo(-width, -length * 0.5, 0, 0);
    leafPath.close();

    final leafPaint = Paint()
      ..shader = LinearGradient(
        colors: [color, color.withValues(alpha: 0.75)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(-width, -length, width * 2, length));

    canvas.drawPath(leafPath, leafPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
