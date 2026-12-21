import 'dart:math';
import 'package:flutter/material.dart';

class SuurennuslasiWidget extends StatelessWidget {
  final List<List<String>> lauta;
  final Point<int> keskus;
  final Offset sormi;
  final double lautaKoko;

  const SuurennuslasiWidget({
    super.key,
    required this.lauta,
    required this.keskus,
    required this.sormi,
    required this.lautaKoko,
  });

  @override
  Widget build(BuildContext context) {
    const double lasinKoko = 136.0;
    final int koko = lauta.length;

    final double left =
        (sormi.dx - lasinKoko / 2).clamp(4.0, lautaKoko - lasinKoko - 4.0);
    double top = sormi.dy - lasinKoko - 44.0;
    if (4.0 > top) {
      top = (sormi.dy + 36.0).clamp(4.0, lautaKoko - lasinKoko - 4.0);
    }

    final bool onVapaa = lauta[keskus.x][keskus.y] == '';

    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: Container(
          width: lasinKoko,
          height: lasinKoko,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(
              color: onVapaa ? Colors.indigo : Colors.red.shade400,
              width: 3.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipOval(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: List.generate(4, (dr) {
                  final r = keskus.x + (dr - 1);
                  return Expanded(
                    child: Row(
                      children: List.generate(4, (ds) {
                        final s = keskus.y + (ds - 1);
                        final onKeskus = dr == 1 && ds == 1;
                        final onLaudalla =
                            r >= 0 && koko > r && s >= 0 && koko > s;
                        final arvo = onLaudalla ? lauta[r][s] : '';

                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.all(1.2),
                            decoration: BoxDecoration(
                              color: !onLaudalla
                                  ? Colors.grey.shade300
                                  : onKeskus
                                      ? (arvo == ''
                                          ? Colors.indigo.shade100
                                          : Colors.red.shade100)
                                      : const Color(0xFFEEF1F6),
                              borderRadius: BorderRadius.circular(4),
                              border: onKeskus
                                  ? Border.all(
                                      color: arvo == ''
                                          ? Colors.indigo
                                          : Colors.red.shade700,
                                      width: 2.0,
                                    )
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              arvo.isNotEmpty
                                  ? arvo
                                  : (onKeskus && onLaudalla ? 'X' : ''),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: arvo == 'O'
                                    ? Colors.pink.shade600
                                    : arvo == 'X'
                                        ? Colors.indigo
                                        : Colors.indigo.withValues(alpha: 0.45),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
