import 'dart:convert';
import 'dart:math';

class SeTaMuisti {
  static const double minKerroin = 0.85;
  static const double maxKerroin = 2.50;
  static const double tavoiteKeskiarvo = 1.25;

  String nimi;
  int pelatutErat;
  int voitot;
  int tappiot;
  int tasapelit;
  int nykyinenTaso; // 0 = Taso 1, 5 = Taso 2, 3 = Taso 3
  Map<String, double> painot;
  List<int> viimeisetTulokset;

  SeTaMuisti({
    this.nimi = 'Oma Se-TÄ',
    this.pelatutErat = 0,
    this.voitot = 0,
    this.tappiot = 0,
    this.tasapelit = 0,
    this.nykyinenTaso = 0,
    Map<String, double>? painot,
    List<int>? viimeisetTulokset,
  }) : painot = painot ?? _oletusPainot(),
       viimeisetTulokset = viimeisetTulokset ?? [];

  static Map<String, double> _oletusPainot() => {
    'hyokkaysKerroin': 1.30,
    'puolustusKerroin': 1.30,
    'kaksoisuhkaBonus': 0.85,
    'keskustaKerroin': 1.94,
    'hyppyKerroin': 0.85,
  };

  double get voittoProsentti {
    if (viimeisetTulokset.isEmpty) {
      return pelatutErat == 0 ? 0.0 : (voitot / pelatutErat) * 100.0;
    }
    final viimeVoitot = viimeisetTulokset.where((t) => t > 0).length;
    return (viimeVoitot / viimeisetTulokset.length) * 100.0;
  }

  double get tappioProsentti {
    if (viimeisetTulokset.isEmpty) {
      return pelatutErat == 0 ? 100.0 : (tappiot / pelatutErat) * 100.0;
    }
    final viimeTappiot = viimeisetTulokset.where((t) => t < 0).length;
    return (viimeTappiot / viimeisetTulokset.length) * 100.0;
  }

  String get tasoNimi {
    if (nykyinenTaso == 0) return 'Taso 1 (Harjoittelu)';
    if (nykyinenTaso == 5) return 'Taso 2 (Haastaja)';
    return 'Taso 3 (Mestari)';
  }

  String toJsonString() {
    return jsonEncode({
      'versio': 10,
      'nimi': nimi,
      'pelatutErat': pelatutErat,
      'voitot': voitot,
      'tappiot': tappiot,
      'tasapelit': tasapelit,
      'nykyinenTaso': nykyinenTaso,
      'painot': painot,
      'viimeisetTulokset': viimeisetTulokset,
    });
  }

  factory SeTaMuisti.fromJsonString(String jsonStr) {
    final data = jsonDecode(jsonStr) as Map<String, dynamic>;
    final int tallennettuVersio = (data['versio'] as num? ?? 8).toInt();
    final ladatutPainot = _oletusPainot();

    // Päivitetään kertoimet vain jos ne on tallennettu uudella skaalalla (versio >= 9)
    if (tallennettuVersio >= 10) {
      final raakaPainot = data['painot'] as Map<String, dynamic>? ?? {};
      raakaPainot.forEach((k, v) {
        if (ladatutPainot.containsKey(k)) {
          ladatutPainot[k] = (v as num).toDouble().clamp(
            minKerroin,
            maxKerroin,
          );
        }
      });
    }

    final raakaTulokset = data['viimeisetTulokset'] as List<dynamic>? ?? [];

    return SeTaMuisti(
      nimi: data['nimi'] as String? ?? 'Oma Se-TÄ',
      pelatutErat: (data['pelatutErat'] as num? ?? 0).toInt(),
      voitot: (data['voitot'] as num? ?? 0).toInt(),
      tappiot: (data['tappiot'] as num? ?? 0).toInt(),
      tasapelit: (data['tasapelit'] as num? ?? 0).toInt(),
      nykyinenTaso: (data['nykyinenTaso'] as num? ?? 0).toInt(),
      painot: ladatutPainot,
      viimeisetTulokset: raakaTulokset.map((e) => (e as num).toInt()).toList(),
    );
  }
}

class SeTaTekoaly {
  static const int koko = 15;
  static const List<Point<int>> suunnat = [
    Point(0, 1),
    Point(1, 0),
    Point(1, 1),
    Point(1, -1),
  ];

  final Random _satunnainen = Random();
  Map<String, double> _kokeiltavatPainot = {};

  int _vastustajanKaksoisuhat = 0;
  int _vastustajanKeskustaSiirrot = 0;
  int _vastustajanSiirrotYhteensa = 0;

  void aloitaEra() {
    _kokeiltavatPainot = {};
    _vastustajanKaksoisuhat = 0;
    _vastustajanKeskustaSiirrot = 0;
    _vastustajanSiirrotYhteensa = 0;
  }

  void tarkkaileVastustajanSiirtoa(
    List<List<String>> lauta,
    Point<int> siirto, {
    String vastustajaMerkki = 'X',
    String omaMerkki = 'O',
  }) {
    _vastustajanSiirrotYhteensa++;
    final alkuperainen = lauta[siirto.x][siirto.y];
    lauta[siirto.x][siirto.y] = '';

    if (_laskeUhatRuudussa(lauta, siirto.x, siirto.y, vastustajaMerkki) >= 2) {
      _vastustajanKaksoisuhat++;
    }
    final etaisyys =
        (siirto.x - koko ~/ 2).abs() + (siirto.y - koko ~/ 2).abs();
    if (etaisyys <= 4) _vastustajanKeskustaSiirrot++;

    lauta[siirto.x][siirto.y] = alkuperainen;
  }

  Point<int> valitseSiirto(
    List<List<String>> lauta,
    SeTaMuisti muisti, {
    String omaMerkki = 'O',
    double? tutkimisAste,
  }) {
    // Mitä pienempi tappioprosentti (0..100), sitä pienempi satunnainen heilunta
    final double dynaaminenAste =
        tutkimisAste ??
        ((muisti.tappioProsentti / 100.0) * 0.18).clamp(0.01, 0.18);

    if (_kokeiltavatPainot.isEmpty) {
      _kokeiltavatPainot = Map<String, double>.from(muisti.painot);
      if (dynaaminenAste > 0) {
        _kokeiltavatPainot.updateAll((key, val) {
          final muutos = (_satunnainen.nextDouble() - 0.5) * dynaaminenAste;
          return (val + muutos).clamp(
            SeTaMuisti.minKerroin,
            SeTaMuisti.maxKerroin,
          );
        });
      }
    }

    final String vastustaja = omaMerkki == 'O' ? 'X' : 'O';
    final List<({Point<int> piste, double arvo})> ehdokkaat = [];

    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        if (lauta[r][s] != '') continue;
        if (!_onkoNaapureita(lauta, r, s, 2)) continue;

        final double arvo = _arvioiRuutuKokonaisuus(
          lauta,
          r,
          s,
          omaMerkki,
          vastustaja,
          _kokeiltavatPainot,
        );
        ehdokkaat.add((piste: Point(r, s), arvo: arvo));
      }
    }

    if (ehdokkaat.isEmpty) {
      return const Point(koko ~/ 2, koko ~/ 2);
    }

    ehdokkaat.sort((a, b) => b.arvo.compareTo(a.arvo));

    // Pakottava 5-suora (oma voitto tai vastustajan 5-suoran esto) tai avoin 4 tehdään heti
    if (ehdokkaat.first.arvo >= 18000.0) {
      return ehdokkaat.first.piste;
    }

    // 2 siirron taktinen tarkistus top-5 ehdokkaalle
    final int tutkittavat = min(5, ehdokkaat.length);
    Point<int> parasPiste = ehdokkaat.first.piste;
    double parasLoppuArvo = -double.infinity;

    for (int i = 0; i < tutkittavat; i++) {
      final ehdokas = ehdokkaat[i];
      lauta[ehdokas.piste.x][ehdokas.piste.y] = omaMerkki;

      double vastustajanMaxUhka = 0.0;
      for (int r = 0; r < koko; r++) {
        for (int s = 0; s < koko; s++) {
          if (lauta[r][s] != '') continue;
          if (!_onkoNaapureita(lauta, r, s, 2)) continue;
          final uhka = _arvioiSuunnatJaHypyt(
            lauta,
            r,
            s,
            vastustaja,
            _kokeiltavatPainot['hyppyKerroin']!,
          );
          if (uhka > vastustajanMaxUhka) vastustajanMaxUhka = uhka;
        }
      }

      lauta[ehdokas.piste.x][ehdokas.piste.y] = '';

      final double sakko = vastustajanMaxUhka >= 18000.0
          ? 50000.0
          : vastustajanMaxUhka * 0.45;
      final double loppuArvo = ehdokas.arvo - sakko;

      if (loppuArvo > parasLoppuArvo) {
        parasLoppuArvo = loppuArvo;
        parasPiste = ehdokas.piste;
      }
    }

    return parasPiste;
  }

  double _arvioiRuutuKokonaisuus(
    List<List<String>> lauta,
    int r,
    int s,
    String omaMerkki,
    String vastustaja,
    Map<String, double> painot,
  ) {
    final double hyppyK = painot['hyppyKerroin']!;
    final double hyokkays =
        _arvioiSuunnatJaHypyt(lauta, r, s, omaMerkki, hyppyK) *
        painot['hyokkaysKerroin']!;
    final double puolustus =
        _arvioiSuunnatJaHypyt(lauta, r, s, vastustaja, hyppyK) *
        painot['puolustusKerroin']!;

    final int omatUhat = _laskeUhatRuudussa(lauta, r, s, omaMerkki);
    final int vastUhat = _laskeUhatRuudussa(lauta, r, s, vastustaja);
    double kaksoisuhka = 0.0;
    if (omatUhat >= 2) kaksoisuhka += 3500.0 * painot['kaksoisuhkaBonus']!;
    if (vastUhat >= 2) kaksoisuhka += 3300.0 * painot['kaksoisuhkaBonus']!;

    final etaisyys = (r - koko ~/ 2).abs() + (s - koko ~/ 2).abs();
    final double keskusta =
        max(0, (14 - etaisyys) * 14.0) * painot['keskustaKerroin']!;

    return hyokkays + puolustus + kaksoisuhka + keskusta;
  }

  void opiErasta(SeTaMuisti muisti, {required int tulos}) {
    muisti.pelatutErat++;
    if (tulos > 0) {
      muisti.voitot++;
    } else if (tulos < 0) {
      muisti.tappiot++;
    } else {
      muisti.tasapelit++;
    }

    muisti.viimeisetTulokset.add(tulos);
    if (muisti.viimeisetTulokset.length > 50) {
      muisti.viimeisetTulokset.removeAt(0);
    }

    if (tulos > 0 && _kokeiltavatPainot.isNotEmpty) {
      // Oma voitto: omaksutaan voittava painotus
      const double oppimisNopeus = 0.15;
      muisti.painot.forEach((key, vanhaArvo) {
        final kokeiltuArvo = _kokeiltavatPainot[key] ?? vanhaArvo;
        final ero = kokeiltuArvo - vanhaArvo;
        muisti.painot[key] = (vanhaArvo + (ero * oppimisNopeus)).clamp(
          SeTaMuisti.minKerroin,
          SeTaMuisti.maxKerroin,
        );
      });
    } else if (tulos < 0 && _vastustajanSiirrotYhteensa > 0) {
      // Tappio: vahvistetaan niitä osa-alueita, joilla vastustaja ratkaisi pelin
      if (_vastustajanKaksoisuhat >= 2) {
        muisti.painot['kaksoisuhkaBonus'] =
            (muisti.painot['kaksoisuhkaBonus']! + 0.025).clamp(
              SeTaMuisti.minKerroin,
              SeTaMuisti.maxKerroin,
            );
        muisti.painot['hyppyKerroin'] =
            (muisti.painot['hyppyKerroin']! + 0.02).clamp(
              SeTaMuisti.minKerroin,
              SeTaMuisti.maxKerroin,
            );
      }
      if (_vastustajanKeskustaSiirrot / _vastustajanSiirrotYhteensa > 0.45) {
        muisti.painot['keskustaKerroin'] =
            (muisti.painot['keskustaKerroin']! + 0.02).clamp(
              SeTaMuisti.minKerroin,
              SeTaMuisti.maxKerroin,
            );
      }
if (muisti.painot['puolustusKerroin']! <=
muisti.painot['hyokkaysKerroin']!) {
muisti.painot['puolustusKerroin'] =
(muisti.painot['puolustusKerroin']! + 0.02).clamp(
SeTaMuisti.minKerroin,
SeTaMuisti.maxKerroin,
);
} else {
muisti.painot['hyokkaysKerroin'] =
(muisti.painot['hyokkaysKerroin']! + 0.02).clamp(
SeTaMuisti.minKerroin,
SeTaMuisti.maxKerroin,
);
}
}
// Normalisoidaan kertoimet, jotta niiden keskiarvo pysyy tavoitteessa (1.20)
// eikä kaikki kertoimet nouse yhdessä ylärajaan
_normalisoiPainot(muisti.painot);
// Automaattinen tason nosto kun nykyisellä tasolla on >= 30 erää ja tappio-% <= 30 %
if (muisti.viimeisetTulokset.length >= 30 &&
muisti.tappioProsentti <= 30.0) {
if (muisti.nykyinenTaso == 0) {
muisti.nykyinenTaso = 5;
muisti.viimeisetTulokset.clear();
} else if (muisti.nykyinenTaso == 5) {
muisti.nykyinenTaso = 3;
muisti.viimeisetTulokset.clear();
}
}
_kokeiltavatPainot = {};
}
void _normalisoiPainot(Map<String, double> painot) {
if (painot.isEmpty) return;
final double summa = painot.values.fold(0.0, (a, b) => a + b);
final double nykyinenKa = summa / painot.length;
if (nykyinenKa <= 0) return;
final double suhde = SeTaMuisti.tavoiteKeskiarvo / nykyinenKa;
painot.updateAll(
(key, val) => (val * suhde).clamp(
SeTaMuisti.minKerroin,
SeTaMuisti.maxKerroin,
),
);
}
double _arvioiSuunnatJaHypyt(
List<List> lauta,
int rivi,
int sarake,
String merkki,
double hyppyKerroin,
) {
double pisteet = 0.0;
for (final suunta in suunnat) {
final int dr = suunta.x.toInt();
final int ds = suunta.y.toInt();
int maara = 1;
int avoimet = 0;
int r = rivi + dr;
int s = sarake + ds;
while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
maara++;
r += dr;
s += ds;
}
final bool etuAuki = _onLaudalla(r, s) && lauta[r][s] == '';
if (etuAuki) avoimet++;
int etuHyppyOmat = 0;
if (etuAuki) {
int hr = r + dr;
int hs = s + ds;
while (_onLaudalla(hr, hs) && lauta[hr][hs] == merkki) {
etuHyppyOmat++;
hr += dr;
hs += ds;
}
}
r = rivi - dr;
s = sarake - ds;
while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
maara++;
r -= dr;
s -= ds;
}
final bool takaAuki = _onLaudalla(r, s) && lauta[r][s] == '';
if (takaAuki) avoimet++;
int takaHyppyOmat = 0;
if (takaAuki) {
int hr = r - dr;
int hs = s - ds;
while (_onLaudalla(hr, hs) && lauta[hr][hs] == merkki) {
takaHyppyOmat++;
hr -= dr;
hs -= ds;
}
}
if (maara >= 5) {
pisteet += 100000.0;
} else if (maara == 4) {
pisteet += (avoimet == 2) ? 20000.0 : (avoimet == 1 ? 4500.0 : 0.0);
} else if (maara == 3) {
pisteet += (avoimet == 2) ? 2200.0 : (avoimet == 1 ? 420.0 : 0.0);
} else if (maara == 2) {
pisteet += (avoimet == 2) ? 220.0 : (avoimet == 1 ? 40.0 : 0.0);
} else {
pisteet += avoimet * 10.0;
}
final int parasHyppy = max(etuHyppyOmat, takaHyppyOmat);
if (maara < 5 && parasHyppy > 0) {
final int yht = maara + parasHyppy;
if (yht >= 4) {
pisteet += 3500.0 * hyppyKerroin;
} else if (yht == 3 && avoimet == 2) {
pisteet += 1100.0 * hyppyKerroin;
}
}
}
return pisteet;
}
int _laskeUhatRuudussa(
List<List> lauta,
int rivi,
int sarake,
String merkki,
) {
int uhat = 0;
for (final suunta in suunnat) {
final int dr = suunta.x.toInt();
final int ds = suunta.y.toInt();
int maara = 1;
int avoimet = 0;
int r = rivi + dr;
int s = sarake + ds;
while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
maara++;
r += dr;
s += ds;
}
if (_onLaudalla(r, s) && lauta[r][s] == '') avoimet++;
r = rivi - dr;
s = sarake - ds;
while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
maara++;
r -= dr;
s -= ds;
}
if (_onLaudalla(r, s) && lauta[r][s] == '') avoimet++;
if ((maara == 3 && avoimet == 2) || (maara == 4 && avoimet >= 1)) {
uhat++;
}
}
return uhat;
}
bool _onkoNaapureita(
List<List> lauta,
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
bool _onLaudalla(int r, int s) => r >= 0 && r < koko && s >= 0 && s < koko;
}