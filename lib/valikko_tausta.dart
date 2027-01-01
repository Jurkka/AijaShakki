import 'dart:math';

import 'package:material_ui/material_ui.dart';

class ValikkoTausta extends StatelessWidget {
  final Widget child;
  const ValikkoTausta({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(painter: _AijaShakkiKokoRuudukkoPainter()),
        ),
        // Kevyt vaalea sävy alaosassa, joka pitää painikkeet selkeinä mutta
        // päästää koko ikkunan ruudukon hyvin läpi
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.30, 0.48, 1.0],
                colors: [
                  const Color(0xFFF4F6FA).withValues(alpha: 0.04),
                  const Color(0xFFF4F6FA).withValues(alpha: 0.22),
                  const Color(0xFFF4F6FA).withValues(alpha: 0.68),
                  const Color(0xFFF4F6FA).withValues(alpha: 0.74),
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _AijaShakkiKokoRuudukkoPainter extends CustomPainter {
  // Pelitilanteen asetelma nostettuna 2 ruutua ylemmäs (X = indigo, O = pinkki, W = voittorivi)
  static const List<List<String>> _esimerkkiPeli = [
    ['', '', '', 'O', '', '', '', '', '', '', '', '', '', '', ''],
    ['', '', '', '', 'X', '', '', '', '', '', 'O', '', '', '', ''],
    ['', '', '', '', '', 'X', 'O', '', '', 'X', '', '', '', '', ''],
    ['', '', '', 'O', '', 'O', 'X', 'X', 'W', '', '', '', '', '', ''],
    ['', '', '', '', 'X', 'X', 'O', 'W', 'O', '', '', '', '', '', ''],
    ['', '', '', '', '', 'O', 'W', 'X', 'O', 'X', '', '', '', '', ''],
    ['', '', '', '', 'X', 'W', 'X', 'O', 'X', '', '', '', '', '', ''],
    ['', '', '', '', 'W', 'O', '', '', '', 'O', '', '', '', '', ''],
    ['', '', '', 'O', '', '', '', '', '', '', 'X', '', '', '', ''],
    ['', '', '', '', '', '', '', '', '', '', '', '', '', '', ''],
    ['', '', '', '', '', '', '', '', '', '', '', '', '', '', ''],
    ['', '', '', '', '', '', '', '', '', '', '', '', '', '', ''],
    ['', '', '', '', '', '', '', '', '', '', '', '', '', '', ''],
    ['', '', '', '', '', '', '', '', '', '', '', '', '', '', ''],
    ['', '', '', '', '', '', '', '', '', '', '', '', '', '', ''],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Koko ikkunan kattava taustapohja
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF6F8FE),
    );

    const int koko = 15;
    final double ruutu = min(size.width / 13.0, size.height / 18.0);
    final double lautaLeveys = koko * ruutu;
    final double alkuX = (size.width - lautaLeveys) / 2;
    const double alkuY = 8.0;

    // 2. Vahvennettu koko ikkunan peittävä ruudukko reunasta reunaan
    final viivaMaali = Paint()
      ..color = Colors.indigo.withValues(alpha: 0.24)
      ..strokeWidth = 1.25;

    final double ekaX = alkuX - (alkuX / ruutu).ceil() * ruutu;
    for (double x = ekaX; x <= size.width + ruutu; x += ruutu) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), viivaMaali);
    }

    final double ekaY = alkuY - (alkuY / ruutu).ceil() * ruutu;
    for (double y = ekaY; y <= size.height + ruutu; y += ruutu) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), viivaMaali);
    }

    // Keskipisteen merkki pelitilanteen keskelle (nostettuna 2 ruutua ylemmäs)
    final keskiPiste = Offset(alkuX + 7.5 * ruutu, alkuY + 5.5 * ruutu);
    canvas.drawCircle(
      keskiPiste,
      ruutu * 0.13,
      Paint()..color = Colors.indigo.withValues(alpha: 0.35),
    );

    // 3. Piirrä pelimerkit ja hehkuva voittorivi yläpuoliskoon
    final xMaali = Paint()
      ..color = Colors.indigo.withValues(alpha: 0.78)
      ..strokeWidth = max(2.4, ruutu * 0.12)
      ..strokeCap = StrokeCap.round;

    final voittoXMaali = Paint()
      ..color = Colors.green.shade700
      ..strokeWidth = max(3.0, ruutu * 0.14)
      ..strokeCap = StrokeCap.round;

    final oMaali = Paint()
      ..color = Colors.pink.shade600.withValues(alpha: 0.78)
      ..strokeWidth = max(2.4, ruutu * 0.12)
      ..style = PaintingStyle.stroke;

    final voittoRuutuTausta = Paint()
      ..color = Colors.green.withValues(alpha: 0.24);

    final List<Offset> voittoPisteet = [];

    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        final merkki = _esimerkkiPeli[r][s];
        if (merkki.isEmpty) continue;

        final ruutuRect = Rect.fromLTWH(
          alkuX + s * ruutu,
          alkuY + r * ruutu,
          ruutu,
          ruutu,
        );
        final keski = ruutuRect.center;
        final double sade = ruutu * 0.31;

        if (merkki == 'W') {
          canvas.drawRect(ruutuRect, voittoRuutuTausta);
          _piirraX(canvas, keski, sade, voittoXMaali);
          voittoPisteet.add(keski);
        } else if (merkki == 'X') {
          _piirraX(canvas, keski, sade, xMaali);
        } else if (merkki == 'O') {
          canvas.drawCircle(keski, sade, oMaali);
        }
      }
    }

    if (voittoPisteet.length >= 2) {
      final linjaMaali = Paint()
        ..color = Colors.green.shade600.withValues(alpha: 0.70)
        ..strokeWidth = max(3.5, ruutu * 0.15)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(voittoPisteet.first, voittoPisteet.last, linjaMaali);
    }
  }

  void _piirraX(Canvas canvas, Offset keski, double sade, Paint maali) {
    canvas.drawLine(
      Offset(keski.dx - sade, keski.dy - sade),
      Offset(keski.dx + sade, keski.dy + sade),
      maali,
    );
    canvas.drawLine(
      Offset(keski.dx + sade, keski.dy - sade),
      Offset(keski.dx - sade, keski.dy + sade),
      maali,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
