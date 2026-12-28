import 'dart:math';

class UhkaTulos {
  final List<Point<int>> ruudut;
  final String? viesti;
  final bool vakava;

  const UhkaTulos({
    required this.ruudut,
    required this.viesti,
    required this.vakava,
  });
}

class AijaTekoaly {
  static const int koko = 15;
  static const int voittoPituus = 5;

  static final List<List<int>> suunnat = [
    List<int>.of([0, 1]),
    List<int>.of([1, 0]),
    List<int>.of([1, 1]),
    List<int>.of([1, -1]),
  ];

  final Random _satunnainen = Random();

  /// Tunnistaa vaaralliset 3 ja 4 peräkkäisen merkin jonot (oletuksena Äijän 'O')
  UhkaTulos tarkistaAijanUhat(List<List<String>> lauta, {String merkki = 'O'}) {
    final Set<Point<int>> loydetyt = {};
    int maxPituus = 0;
    int maxAvoimet = 0;

    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        if (lauta[r][s] != merkki) continue;

        for (final suunta in suunnat) {
          final prevR = r - suunta[0];
          final prevS = s - suunta[1];
          if (_onLaudalla(prevR, prevS) && lauta[prevR][prevS] == merkki) {
            continue;
          }

          final List<Point<int>> jono = [];
          int cr = r;
          int cs = s;
          while (_onLaudalla(cr, cs) && lauta[cr][cs] == merkki) {
            jono.add(Point<int>(cr, cs));
            cr += suunta[0];
            cs += suunta[1];
          }

          if (jono.length >= 3) {
            int avoimet = 0;
            if (_onLaudalla(prevR, prevS) && lauta[prevR][prevS] == '') {
              avoimet++;
            }
            if (_onLaudalla(cr, cs) && lauta[cr][cs] == '') {
              avoimet++;
            }

            if ((jono.length == 4 && avoimet >= 1) ||
                (jono.length == 3 && avoimet == 2)) {
              loydetyt.addAll(jono);
              if (jono.length > maxPituus ||
                  (jono.length == maxPituus && avoimet > maxAvoimet)) {
                maxPituus = jono.length;
                maxAvoimet = avoimet;
              }
            }
          }
        }
      }
    }

    if (loydetyt.isEmpty) {
      return const UhkaTulos(ruudut: [], viesti: null, vakava: false);
    }

    if (maxPituus >= 4) {
      return UhkaTulos(
        ruudut: loydetyt.toList(),
        viesti:
            'Uhkavaroitus! Minulla on jo neljä $merkki-merkkiä rivissä – estä viides laittamalla X vapaaseen päähän!',
        vakava: true,
      );
    }

    return UhkaTulos(
      ruudut: loydetyt.toList(),
      viesti:
          'Puolustusvinkki: Rakensin kolmen $merkki-merkin rivin, jonka molemmat päät ovat auki. Tuki toinen pää heti!',
      vakava: false,
    );
  }

  List<Point<int>> etsiVoittorivi(
    List<List<String>> lauta,
    int rivi,
    int sarake,
    String merkki,
  ) {
    for (final suunta in suunnat) {
      final List<Point<int>> riviPisteet = [Point(rivi, sarake)];

      int r = rivi + suunta[0];
      int s = sarake + suunta[1];
      while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
        riviPisteet.add(Point(r, s));
        r += suunta[0];
        s += suunta[1];
      }

      r = rivi - suunta[0];
      s = sarake - suunta[1];
      while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
        riviPisteet.add(Point(r, s));
        r -= suunta[0];
        s -= suunta[1];
      }

      if (riviPisteet.length >= voittoPituus) {
        return riviPisteet;
      }
    }
    return [];
  }

  (Point<int>, bool) laskeParasSiirto(
    List<List<String>> lauta,
    int? valittuAikaMin, {
    String omaMerkki = 'O',
  }) {
    final String vastustajaMerkki = omaMerkki == 'O' ? 'X' : 'O';
    final bool onHarjoittelu = valittuAikaMin == 0;
    final List<({Point<int> piste, int arvo, int puolustus})> ehdokkaat = [];

    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        if (lauta[r][s] != '') continue;
        if (!_onkoNaapureita(lauta, r, s, 2)) continue;

        final int hyokkays = _arvioiRuutu(lauta, r, s, omaMerkki);
        final int puolustus = _arvioiRuutu(lauta, r, s, vastustajaMerkki);
        final int kokonaisPisteet;

        if (onHarjoittelu) {
          kokonaisPisteet =
              (hyokkays * 0.72).round() +
              (puolustus * 0.45).round() +
              _satunnainen.nextInt(1150);
        } else if (valittuAikaMin == 5) {
          kokonaisPisteet =
              hyokkays + (puolustus * 0.90).round() + _satunnainen.nextInt(400);
        } else {
          final int jatko = _arvioiJatkoPotentiaali(lauta, r, s, omaMerkki);
          kokonaisPisteet =
              (hyokkays * 1.25).round() + (puolustus * 1.15).round() + jatko;
        }

        ehdokkaat.add((
          piste: Point(r, s),
          arvo: kokonaisPisteet,
          puolustus: puolustus,
        ));
      }
    }

    if (ehdokkaat.isEmpty) {
      return (const Point(koko ~/ 2, koko ~/ 2), false);
    }

    ehdokkaat.sort((a, b) => b.arvo.compareTo(a.arvo));

    if (onHarjoittelu && ehdokkaat.length > 1 && ehdokkaat.first.arvo < 14000) {
      final valikoima = min(3, ehdokkaat.length);
      final valittu = ehdokkaat[_satunnainen.nextInt(valikoima)];
      return (valittu.piste, valittu.puolustus >= 3500);
    } else if (valittuAikaMin == 5 &&
        ehdokkaat.length > 1 &&
        ehdokkaat.first.arvo < 50000 &&
        _satunnainen.nextDouble() < 0.25) {
      final valittu = ehdokkaat[1];
      return (valittu.piste, valittu.puolustus >= 1500);
    }

    final parhaat = ehdokkaat
        .where((e) => e.arvo == ehdokkaat.first.arvo)
        .toList();
    final valittu = parhaat[_satunnainen.nextInt(parhaat.length)];
    return (valittu.piste, valittu.puolustus >= 1500);
  }

  int _arvioiJatkoPotentiaali(
    List<List<String>> lauta,
    int rivi,
    int sarake,
    String omaMerkki,
  ) {
    final etaisyys = (rivi - koko ~/ 2).abs() + (sarake - koko ~/ 2).abs();
    final int keskustaBonus = max(0, (14 - etaisyys) * 12);

    lauta[rivi][sarake] = omaMerkki;
    int uhkaSuunnat = 0;
    for (int dr = -1; dr <= 1; dr++) {
      for (int ds = -1; ds <= 1; ds++) {
        if (dr == 0 && ds == 0) continue;
        final nr = rivi + dr;
        final ns = sarake + ds;
        if (_onLaudalla(nr, ns) && lauta[nr][ns] == omaMerkki) {
          uhkaSuunnat++;
        }
      }
    }
    lauta[rivi][sarake] = '';

    return keskustaBonus + (uhkaSuunnat * 45);
  }

  bool _onkoNaapureita(
    List<List<String>> lauta,
    int rivi,
    int sarake,
    int sade,
  ) {
    for (int dr = -sade; dr <= sade; dr++) {
      for (int ds = -sade; ds <= sade; ds++) {
        final nr = rivi + dr;
        final ns = sarake + ds;
        if (_onLaudalla(nr, ns) && lauta[nr][ns] != '') return true;
      }
    }
    return false;
  }

  int _arvioiRuutu(
    List<List<String>> lauta,
    int rivi,
    int sarake,
    String merkki,
  ) {
    int pisteet = 0;

    for (final suunta in suunnat) {
      int maara = 1;
      int avoimet = 0;

      int r = rivi + suunta[0];
      int s = sarake + suunta[1];
      while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
        maara++;
        r += suunta[0];
        s += suunta[1];
      }
      if (_onLaudalla(r, s) && lauta[r][s] == '') avoimet++;

      r = rivi - suunta[0];
      s = sarake - suunta[1];
      while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
        maara++;
        r -= suunta[0];
        s -= suunta[1];
      }
      if (_onLaudalla(r, s) && lauta[r][s] == '') avoimet++;

      if (maara >= 5) {
        pisteet += 100000;
      } else if (maara == 4) {
        pisteet += (avoimet == 2) ? 18000 : (avoimet == 1 ? 4500 : 0);
      } else if (maara == 3) {
        pisteet += (avoimet == 2) ? 1800 : (avoimet == 1 ? 350 : 0);
      } else if (maara == 2) {
        pisteet += (avoimet == 2) ? 180 : (avoimet == 1 ? 35 : 0);
      } else {
        pisteet += avoimet * 6;
      }
    }

    return pisteet;
  }

  bool _onLaudalla(int r, int s) => r >= 0 && r < koko && s >= 0 && s < koko;
}
