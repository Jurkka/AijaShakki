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

  // 3.0 Diagnostiikka & uniikit pelit
  int uniikitOpetusErat;
  int opetusEratYhteensa;
  int tappiotAijaAloitti;
  int tappiotSetaAloitti;
  int tappiotKaksoisuhkaan;
  int tappiotAlkupelissa; // <= 10 siirtoa
  int tappiotKeskipelissa; // 11–22 siirtoa
  int tappiotLoppupelissa; // >= 23 siirtoa
  int tappioSiirrotSumma;

  SeTaMuisti({
    this.nimi = 'Oma Se-TÄ',
    this.pelatutErat = 0,
    this.voitot = 0,
    this.tappiot = 0,
    this.tasapelit = 0,
    this.nykyinenTaso = 0,
    Map<String, double>? painot,
    List<int>? viimeisetTulokset,
    this.uniikitOpetusErat = 0,
    this.opetusEratYhteensa = 0,
    this.tappiotAijaAloitti = 0,
    this.tappiotSetaAloitti = 0,
    this.tappiotKaksoisuhkaan = 0,
    this.tappiotAlkupelissa = 0,
    this.tappiotKeskipelissa = 0,
    this.tappiotLoppupelissa = 0,
    this.tappioSiirrotSumma = 0,
  }) : painot = painot ?? _oletusPainot(),
       viimeisetTulokset = viimeisetTulokset ?? [];

  static Map<String, double> _oletusPainot() => {
    'hyokkaysKerroin': 1.70,
    'puolustusKerroin': 1.68,
    'kaksoisuhkaBonus': 0.85,
    'keskustaKerroin': 1.18,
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

  double get tasapeliProsentti {
    if (pelatutErat == 0) return 0.0;
    return (tasapelit / pelatutErat) * 100.0;
  }

  double get uniikkiusProsentti {
    if (opetusEratYhteensa == 0) return 100.0;
    return (uniikitOpetusErat / opetusEratYhteensa) * 100.0;
  }

  double get keskiTappioPituus {
    final int kirjattuTappiot = tappiotAijaAloitti + tappiotSetaAloitti;
    if (kirjattuTappiot == 0) return 0.0;
    return tappioSiirrotSumma / kirjattuTappiot;
  }

  String get tasoNimi {
    if (nykyinenTaso == 0) return 'Taso 1 (Harjoittelu)';
    if (nykyinenTaso == 5) return 'Taso 2 (Haastaja)';
    return 'Taso 3 (Mestari)';
  }

  void nollaaDiagnostiikka() {
    uniikitOpetusErat = 0;
    opetusEratYhteensa = 0;
    tappiotAijaAloitti = 0;
    tappiotSetaAloitti = 0;
    tappiotKaksoisuhkaan = 0;
    tappiotAlkupelissa = 0;
    tappiotKeskipelissa = 0;
    tappiotLoppupelissa = 0;
    tappioSiirrotSumma = 0;
  }

  String toJsonString() {
    return jsonEncode({
      'versio': 11,
      'nimi': nimi,
      'pelatutErat': pelatutErat,
      'voitot': voitot,
      'tappiot': tappiot,
      'tasapelit': tasapelit,
      'nykyinenTaso': nykyinenTaso,
      'painot': painot,
      'viimeisetTulokset': viimeisetTulokset,
      'uniikitOpetusErat': uniikitOpetusErat,
      'opetusEratYhteensa': opetusEratYhteensa,
      'tappiotAijaAloitti': tappiotAijaAloitti,
      'tappiotSetaAloitti': tappiotSetaAloitti,
      'tappiotKaksoisuhkaan': tappiotKaksoisuhkaan,
      'tappiotAlkupelissa': tappiotAlkupelissa,
      'tappiotKeskipelissa': tappiotKeskipelissa,
      'tappiotLoppupelissa': tappiotLoppupelissa,
      'tappioSiirrotSumma': tappioSiirrotSumma,
    });
  }

  factory SeTaMuisti.fromJsonString(String jsonStr) {
    final data = jsonDecode(jsonStr) as Map<String, dynamic>;
    final int tallennettuVersio = (data['versio'] as num? ?? 8).toInt();
    final ladatutPainot = _oletusPainot();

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
      uniikitOpetusErat: (data['uniikitOpetusErat'] as num? ?? 0).toInt(),
      opetusEratYhteensa: (data['opetusEratYhteensa'] as num? ?? 0).toInt(),
      tappiotAijaAloitti: (data['tappiotAijaAloitti'] as num? ?? 0).toInt(),
      tappiotSetaAloitti: (data['tappiotSetaAloitti'] as num? ?? 0).toInt(),
      tappiotKaksoisuhkaan: (data['tappiotKaksoisuhkaan'] as num? ?? 0).toInt(),
      tappiotAlkupelissa: (data['tappiotAlkupelissa'] as num? ?? 0).toInt(),
      tappiotKeskipelissa: (data['tappiotKeskipelissa'] as num? ?? 0).toInt(),
      tappiotLoppupelissa: (data['tappiotLoppupelissa'] as num? ?? 0).toInt(),
      tappioSiirrotSumma: (data['tappioSiirrotSumma'] as num? ?? 0).toInt(),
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
  int _vastustajanVahvatUhat = 0;
  int _omatNeljanSuorat = 0;
  int _vastustajanNeljanSuorat = 0;
  void aloitaEra() {
    _kokeiltavatPainot = {};
    _vastustajanKaksoisuhat = 0;
    _vastustajanKeskustaSiirrot = 0;
    _vastustajanSiirrotYhteensa = 0;
    _vastustajanVahvatUhat = 0;
    _omatNeljanSuorat = 0;
    _vastustajanNeljanSuorat = 0;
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

    final int uhat = _laskeUhatRuudussa(
      lauta,
      siirto.x,
      siirto.y,
      vastustajaMerkki,
    );
    if (uhat >= 2) {
      _vastustajanKaksoisuhat++;
    }
    if (uhat >= 1) {
      _vastustajanVahvatUhat++;
    }
    final etaisyys =
        (siirto.x - koko ~/ 2).abs() + (siirto.y - koko ~/ 2).abs();
    if (etaisyys <= 4) _vastustajanKeskustaSiirrot++;

    lauta[siirto.x][siirto.y] = alkuperainen;
  }

  void kirjaaTappioAnalyysi(
    SeTaMuisti muisti, {
    required bool setaAloitti,
    required int siirtojenMaara,
    required List<List<String>> lauta,
    required Point<int> voittosiirto,
    String vastustajaMerkki = 'X',
  }) {
    if (setaAloitti) {
      muisti.tappiotSetaAloitti++;
    } else {
      muisti.tappiotAijaAloitti++;
    }

    muisti.tappioSiirrotSumma += siirtojenMaara;

    if (siirtojenMaara <= 10) {
      muisti.tappiotAlkupelissa++;
    } else if (siirtojenMaara <= 22) {
      muisti.tappiotKeskipelissa++;
    } else {
      muisti.tappiotLoppupelissa++;
    }

    final alkuperainen = lauta[voittosiirto.x][voittosiirto.y];
    lauta[voittosiirto.x][voittosiirto.y] = '';
    final int uhat = _laskeUhatRuudussa(
      lauta,
      voittosiirto.x,
      voittosiirto.y,
      vastustajaMerkki,
    );
    lauta[voittosiirto.x][voittosiirto.y] = alkuperainen;

    if (uhat >= 2) {
      muisti.tappiotKaksoisuhkaan++;
    }
  }

  /// Mukauttaa eräkohtaisia kertoimia lennosta vastustajan pelityylin mukaan
  Map<String, double> _haeMukautetutPainot(int siirtojaLaudalla) {
    final mukautetut = Map<String, double>.from(_kokeiltavatPainot);
    if (_vastustajanSiirrotYhteensa < 3) return mukautetut;

    final double uhkaSuhde =
        _vastustajanVahvatUhat / _vastustajanSiirrotYhteensa;
    final double keskustaSuhde =
        _vastustajanKeskustaSiirrot / _vastustajanSiirrotYhteensa;

    // 1. Aggressiivinen tai kaksoisuhkia rakentava vastustaja -> tiukennetaan puolustusta
    if (_vastustajanKaksoisuhat >= 1 || uhkaSuhde > 0.42) {
      mukautetut['puolustusKerroin'] = (mukautetut['puolustusKerroin']! * 1.16)
          .clamp(SeTaMuisti.minKerroin, SeTaMuisti.maxKerroin);
      mukautetut['kaksoisuhkaBonus'] = (mukautetut['kaksoisuhkaBonus']! * 1.25)
          .clamp(SeTaMuisti.minKerroin, SeTaMuisti.maxKerroin);
      mukautetut['hyppyKerroin'] = (mukautetut['hyppyKerroin']! * 1.15).clamp(
        SeTaMuisti.minKerroin,
        SeTaMuisti.maxKerroin,
      );
    }
    // 2. Passiivinen puolustusmuuri -> nostetaan omaa hyökkäystä voiton hakemiseksi
    else if (uhkaSuhde < 0.22 && siirtojaLaudalla >= 10) {
      mukautetut['hyokkaysKerroin'] = (mukautetut['hyokkaysKerroin']! * 1.18)
          .clamp(SeTaMuisti.minKerroin, SeTaMuisti.maxKerroin);
      if (keskustaSuhde < 0.35) {
        mukautetut['keskustaKerroin'] =
            (mukautetut['keskustaKerroin']! * 1.12).clamp(
              SeTaMuisti.minKerroin,
              SeTaMuisti.maxKerroin,
            );
      }
    }

    // 3. Myöhäinen loppupeli (> 55 siirtoa) kovan paineen alla -> varmistetaan tasapeli
    if (siirtojaLaudalla > 55 && uhkaSuhde > 0.35) {
      mukautetut['puolustusKerroin'] = (mukautetut['puolustusKerroin']! * 1.15)
          .clamp(SeTaMuisti.minKerroin, SeTaMuisti.maxKerroin);
    }

    return mukautetut;
  }

  Point<int> valitseSiirto(
    List<List<String>> lauta,
    SeTaMuisti muisti, {
    String omaMerkki = 'O',
    double? tutkimisAste,
    bool onOpetus = false,
  }) {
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

    int siirtojaLaudalla = 0;
    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        if (lauta[r][s] != '') siirtojaLaudalla++;
      }
    }
    final Map<String, double> aktiivisetPainot = _haeMukautetutPainot(
      siirtojaLaudalla,
    );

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
          aktiivisetPainot,
        );
        ehdokkaat.add((piste: Point<int>(r, s), arvo: arvo));
      }
    }

    if (ehdokkaat.isEmpty) {
      return const Point<int>(koko ~/ 2, koko ~/ 2);
    }

    ehdokkaat.sort((a, b) => b.arvo.compareTo(a.arvo));

    // 1. Välitön 5-suora (oma voitto tai vastustajan 5-suoran pakollinen esto)
    if (ehdokkaat.first.arvo >= 90000.0) {
      return ehdokkaat.first.piste;
    }

    // 2. Oma VCF-pakkovoittohaku (etsii 6 siirron pakottavan 4:n suorien ketjun)
    final Point<int>? omaVcf = _etsiVcfVoitto(lauta, omaMerkki, vastustaja, 6);
    if (omaVcf != null) {
      return omaVcf;
    }

    // 3. Suora avoin 4 tai vastustajan avoimen 4:n esto
    if (ehdokkaat.first.arvo >= 18000.0) {
      return ehdokkaat.first.piste;
    }

    // 4. Puolustava VCF-esto: tarkistetaan onko vastustajalla 4 siirron pakkovoittoketju
    final Point<int>? vastVcf = _etsiVcfVoitto(lauta, vastustaja, omaMerkki, 4);
    if (vastVcf != null) {
      lauta[vastVcf.x][vastVcf.y] = omaMerkki;
      final bool suoraEstoToimii =
          _etsiVcfVoitto(lauta, vastustaja, omaMerkki, 4) == null;
      lauta[vastVcf.x][vastVcf.y] = '';

      if (suoraEstoToimii) {
        return vastVcf;
      }

      final int estoTutkittavat = min(8, ehdokkaat.length);
      for (int i = 0; i < estoTutkittavat; i++) {
        final Point<int> ehdokas = ehdokkaat[i].piste;
        lauta[ehdokas.x][ehdokas.y] = omaMerkki;
        final bool katkaisee =
            _etsiVcfVoitto(lauta, vastustaja, omaMerkki, 4) == null;
        lauta[ehdokas.x][ehdokas.y] = '';
        if (katkaisee) {
          return ehdokas;
        }
      }
      return vastVcf;
    }

    // 5. Syvempi 3 siirron Alpha-Beta -tarkistus top-6 ehdokkaalle
    final int tutkittavat = min(6, ehdokkaat.length);
    final List<({Point<int> piste, double arvo})> arvioidut = [];
    double parasAlpha = -double.infinity;

    for (int i = 0; i < tutkittavat; i++) {
      final ehdokas = ehdokkaat[i];
      lauta[ehdokas.piste.x][ehdokas.piste.y] = omaMerkki;

      final double polkuArvo = _alphaBeta3Siirtoa(
        lauta,
        omaMerkki,
        vastustaja,
        ehdokas.arvo,
        parasAlpha,
        aktiivisetPainot,
      );

      lauta[ehdokas.piste.x][ehdokas.piste.y] = '';

      if (polkuArvo > parasAlpha) {
        parasAlpha = polkuArvo;
      }
      arvioidut.add((piste: ehdokas.piste, arvo: polkuArvo));
    }

    arvioidut.sort((a, b) => b.arvo.compareTo(a.arvo));

    if (onOpetus && arvioidut.length >= 2 && arvioidut.first.arvo > 0) {
      final double r = _satunnainen.nextDouble();
      if (r < 0.20 && arvioidut[1].arvo > arvioidut.first.arvo * 0.78) {
        return arvioidut[1].piste;
      }
      if (arvioidut.length >= 3 &&
          r < 0.25 &&
          arvioidut[2].arvo > arvioidut.first.arvo * 0.72) {
        return arvioidut[2].piste;
      }
    }

    return arvioidut.first.piste;
  }

  /// 3 siirron taktinen polku: Oma siirto (tehty) -> Vastustajan paras vastaus -> Oma jatko
  double _alphaBeta3Siirtoa(
    List<List<String>> lauta,
    String omaMerkki,
    String vastustaja,
    double omaPerusArvo,
    double alpha,
    Map<String, double> aktiivisetPainot,
  ) {
    final List<({Point<int> piste, double arvo})> vastEhdokkaat = [];
    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        if (lauta[r][s] != '') continue;
        if (!_onkoNaapureita(lauta, r, s, 2)) continue;
        final double uhka = _arvioiRuutuKokonaisuus(
          lauta,
          r,
          s,
          vastustaja,
          omaMerkki,
          aktiivisetPainot,
        );
        vastEhdokkaat.add((piste: Point<int>(r, s), arvo: uhka));
      }
    }

    if (vastEhdokkaat.isEmpty) return omaPerusArvo;
    vastEhdokkaat.sort((a, b) => b.arvo.compareTo(a.arvo));

    if (vastEhdokkaat.first.arvo >= 90000.0) return -95000.0;
    if (vastEhdokkaat.first.arvo >= 18000.0) return omaPerusArvo - 45000.0;

    final int vastTutkittavat = min(3, vastEhdokkaat.length);
    double huonoinTulos = double.infinity;

    for (int j = 0; j < vastTutkittavat; j++) {
      final vSiirto = vastEhdokkaat[j];
      lauta[vSiirto.piste.x][vSiirto.piste.y] = vastustaja;

      double omaJatkoMax = 0.0;
      for (int r = 0; r < koko; r++) {
        for (int s = 0; s < koko; s++) {
          if (lauta[r][s] != '') continue;
          if (!_onkoNaapureita(lauta, r, s, 2)) continue;
          final double jatko = _arvioiSuunnatJaHypyt(
            lauta,
            r,
            s,
            omaMerkki,
            aktiivisetPainot['hyppyKerroin']!,
          );
          if (jatko > omaJatkoMax) omaJatkoMax = jatko;
        }
      }

      lauta[vSiirto.piste.x][vSiirto.piste.y] = '';

      final double tilanneArvo =
          omaPerusArvo - (vSiirto.arvo * 0.48) + (omaJatkoMax * 0.30);

      if (tilanneArvo < huonoinTulos) {
        huonoinTulos = tilanneArvo;
      }
      if (huonoinTulos <= alpha) {
        break;
      }
    }

    return huonoinTulos;
  }

  /// Etsii pakottavan 4:n suorien voittoketjun (VCF) annettuun syvyyteen asti
  Point<int>? _etsiVcfVoitto(
    List<List<String>> lauta,
    String hyokkaaja,
    String puolustaja,
    int syvyys,
  ) {
    if (syvyys <= 0) return null;

    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        if (lauta[r][s] != '') continue;
        if (!_onkoNaapureita(lauta, r, s, 2)) continue;

        final double hyokArvo = _arvioiSuunnatJaHypyt(
          lauta,
          r,
          s,
          hyokkaaja,
          1.0,
        );

        if (hyokArvo >= 19000.0) {
          return Point<int>(r, s);
        }

        if (hyokArvo >= 4200.0 && syvyys > 1) {
          lauta[r][s] = hyokkaaja;
          final Point<int>? pakkoTorjunta = _etsiPakkoTorjunta(
            lauta,
            hyokkaaja,
          );

          if (pakkoTorjunta != null) {
            final double puolVoitto = _arvioiSuunnatJaHypyt(
              lauta,
              pakkoTorjunta.x,
              pakkoTorjunta.y,
              puolustaja,
              1.0,
            );

            if (puolVoitto < 90000.0) {
              lauta[pakkoTorjunta.x][pakkoTorjunta.y] = puolustaja;
              final Point<int>? jatko = _etsiVcfVoitto(
                lauta,
                hyokkaaja,
                puolustaja,
                syvyys - 1,
              );
              lauta[pakkoTorjunta.x][pakkoTorjunta.y] = '';

              if (jatko != null) {
                lauta[r][s] = '';
                return Point<int>(r, s);
              }
            }
          }
          lauta[r][s] = '';
        }
      }
    }
    return null;
  }

  Point<int>? _etsiPakkoTorjunta(List<List<String>> lauta, String hyokkaaja) {
    Point<int>? torjunta;
    int uhkaRuudut = 0;

    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        if (lauta[r][s] != '') continue;
        if (!_onkoNaapureita(lauta, r, s, 1)) continue;
        if (_arvioiSuunnatJaHypyt(lauta, r, s, hyokkaaja, 1.0) >= 90000.0) {
          torjunta = Point<int>(r, s);
          uhkaRuudut++;
          if (uhkaRuudut > 1) return null;
        }
      }
    }
    return uhkaRuudut == 1 ? torjunta : null;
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

  void opiErasta(
    SeTaMuisti muisti, {
    required int tulos,
    double oppimisPaino = 1.0,
  }) {
    muisti.pelatutErat++;
    if (tulos > 0) {
      muisti.voitot++;
    } else if (tulos < 0) {
      muisti.tappiot++;
    } else {
      muisti.tasapelit++;
      final int nelostenEro = _omatNeljanSuorat - _vastustajanNeljanSuorat;
      if (nelostenEro > 0 && _kokeiltavatPainot.isNotEmpty) {
        // Hallittu tasapeli (enemmän 4:n suoria) -> vahvistetaan kokeiltuja painoja kevyesti
        final double oppimisNopeus = 0.06 * oppimisPaino;
        muisti.painot.forEach((key, vanhaArvo) {
          final kokeiltuArvo = _kokeiltavatPainot[key] ?? vanhaArvo;
          final ero = kokeiltuArvo - vanhaArvo;
          muisti.painot[key] = (vanhaArvo + (ero * oppimisNopeus)).clamp(
            SeTaMuisti.minKerroin,
            SeTaMuisti.maxKerroin,
          );
        });
      } else if (nelostenEro < 0) {
        // Vastustaja painosti useammalla 4:n suoralla -> vahvistetaan hieman puolustusta
        muisti.painot['puolustusKerroin'] =
            (muisti.painot['puolustusKerroin']! + 0.01 * oppimisPaino).clamp(
              SeTaMuisti.minKerroin,
              SeTaMuisti.maxKerroin,
            );
      }
    }

muisti.viimeisetTulokset.add(tulos);
if (muisti.viimeisetTulokset.length > 50) {
muisti.viimeisetTulokset.removeAt(0);
}
if (tulos > 0 && _kokeiltavatPainot.isNotEmpty) {
final double oppimisNopeus = 0.15 * oppimisPaino;
muisti.painot.forEach((key, vanhaArvo) {
final kokeiltuArvo = _kokeiltavatPainot[key] ?? vanhaArvo;
final ero = kokeiltuArvo - vanhaArvo;
muisti.painot[key] = (vanhaArvo + (ero * oppimisNopeus)).clamp(
SeTaMuisti.minKerroin,
SeTaMuisti.maxKerroin,
);
});
} else if (tulos < 0 && _vastustajanSiirrotYhteensa > 0) {
final double kerroin = oppimisPaino;
if (_vastustajanKaksoisuhat >= 2) {
muisti.painot['kaksoisuhkaBonus'] =
(muisti.painot['kaksoisuhkaBonus']! + 0.025 * kerroin).clamp(
SeTaMuisti.minKerroin,
SeTaMuisti.maxKerroin,
);
muisti.painot['hyppyKerroin'] =
(muisti.painot['hyppyKerroin']! + 0.02 * kerroin).clamp(
SeTaMuisti.minKerroin,
SeTaMuisti.maxKerroin,
);
}
if (_vastustajanKeskustaSiirrot / _vastustajanSiirrotYhteensa > 0.45) {
muisti.painot['keskustaKerroin'] =
(muisti.painot['keskustaKerroin']! + 0.02 * kerroin).clamp(
SeTaMuisti.minKerroin,
SeTaMuisti.maxKerroin,
);
}
if (muisti.painot['puolustusKerroin']! <=
muisti.painot['hyokkaysKerroin']!) {
muisti.painot['puolustusKerroin'] =
(muisti.painot['puolustusKerroin']! + 0.02 * kerroin).clamp(
SeTaMuisti.minKerroin,
SeTaMuisti.maxKerroin,
);
} else {
muisti.painot['hyokkaysKerroin'] =
(muisti.painot['hyokkaysKerroin']! + 0.02 * kerroin).clamp(
SeTaMuisti.minKerroin,
SeTaMuisti.maxKerroin,
);
}
}
_normalisoiPainot(muisti.painot);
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
    List<List<String>> lauta,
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
    List<List<String>> lauta,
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
 void kirjaaSiirronNeljanSuorat(
    List<List<String>> lauta,
    Point<int> siirto,
    String merkki, {
    required bool onOma,
  }) {
    for (final suunta in suunnat) {
      final int dr = suunta.x.toInt();
      final int ds = suunta.y.toInt();
      int maara = 1;
 
      int r = siirto.x + dr;
      int s = siirto.y + ds;
      while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
        maara++;
        r += dr;
        s += ds;
      }

      r = siirto.x - dr;
      s = siirto.y - ds;
      while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
        maara++;
        r -= dr;
        s -= ds;
      }

      if (maara == 4) {
        if (onOma) {
          _omatNeljanSuorat++;
        } else {
          _vastustajanNeljanSuorat++;
        }
      }
    }
  }

  bool _onLaudalla(int r, int s) => r >= 0 && r < koko && s >= 0 && s < koko;
}
