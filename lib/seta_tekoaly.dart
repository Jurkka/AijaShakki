import 'dart:convert';
import 'dart:math';

class PeliLoki {
  static const int _maxRivit = 800;
  static final List<String> _rivit = <String>[];
  static bool kaytossa = false;

  static void kirjaa(String kategoria, String viesti) {
    if (!kaytossa) return;
    _rivit.add('[$kategoria] $viesti');
    if (_rivit.length > _maxRivit) {
      _rivit.removeAt(0);
    }
  }

  static List<String> get rivit => List<String>.unmodifiable(_rivit);
  static String haeTekstina() => _rivit.join('\n');
  static void tyhjenna() => _rivit.clear();
}

enum OpetusVastustaja {
  kaikki('Kaikki vuorotellen', 'Äijä, TÄ-ti & Mummo'),
  aija('Äijä', 'Äijä'),
  tati('TÄ-ti', 'Aggressiivinen TÄ-ti'),
  mummo('Mummo', 'Puolustava Mummo');

  final String lyhytNimi;
  final String kuvaus;
  const OpetusVastustaja(this.lyhytNimi, this.kuvaus);
}

enum VastustajaTyyppi {
  tasapainoinen('Tasapainoinen'),
  aggressiivinen('Aggressiivinen'),
  puolustava('Puolustava');

  final String nimi;
  const VastustajaTyyppi(this.nimi);

  static VastustajaTyyppi fromName(String? nimi) {
    return VastustajaTyyppi.values.firstWhere(
      (t) => t.name == nimi,
      orElse: () => VastustajaTyyppi.tasapainoinen,
    );
  }
}

class SeTaMuisti {
  static const double minKerroin = 0.85;
  static const double maxKerroin = 2.50;
  static const double maxKeskustaKerroin = 1.30;
  static const double tavoiteKeskiarvo = 1.35;

  String nimi;
  int pelatutErat;
  int voitot;
  int tappiot;
  int tasapelit;
  int nykyinenTaso;

  VastustajaTyyppi viimeisinVastustajaTyyppi;
  Map<VastustajaTyyppi, Map<String, double>> profiiliPainot;
  List<int> viimeisetTulokset;

  int uniikitOpetusErat;
  int opetusEratYhteensa;
  int tappiotAijaAloitti;
  int tappiotSetaAloitti;
  int tappiotKaksoisuhkaan;
  int tappiotAlkupelissa;
  int tappiotKeskipelissa;
  int tappiotLoppupelissa;
  int tappioSiirrotSumma;

  SeTaMuisti({
    this.nimi = 'Oma Se-TÄ',
    this.pelatutErat = 0,
    this.voitot = 0,
    this.tappiot = 0,
    this.tasapelit = 0,
    this.nykyinenTaso = 0,
    this.viimeisinVastustajaTyyppi = VastustajaTyyppi.tasapainoinen,
    Map<String, double>? painot,
    Map<VastustajaTyyppi, Map<String, double>>? profiiliPainot,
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
  }) : profiiliPainot = profiiliPainot ?? _oletusProfiiliPainot(painot),
       viimeisetTulokset = viimeisetTulokset ?? <int>[];

  Map<String, double> get painot => profiiliPainot[viimeisinVastustajaTyyppi]!;

  Map<String, double> haeProfiilinPainot(VastustajaTyyppi tyyppi) =>
      profiiliPainot[tyyppi] ?? _oletusPainotProfiilille(tyyppi);

  static Map<VastustajaTyyppi, Map<String, double>> _oletusProfiiliPainot(
    Map<String, double>? perusPainot,
  ) {
    return {
      for (final tyyppi in VastustajaTyyppi.values)
        tyyppi: perusPainot != null
            ? Map<String, double>.from(perusPainot)
            : _oletusPainotProfiilille(tyyppi),
    };
  }

  static Map<String, double> _oletusPainotProfiilille(VastustajaTyyppi tyyppi) {
    return switch (tyyppi) {
      VastustajaTyyppi.aggressiivinen => {
        'hyokkaysKerroin': 1.585,
        'puolustusKerroin': 1.589,
        'kaksoisuhkaBonus': 1.350,
        'keskustaKerroin': 0.852,
        'hyppyKerroin': 1.350,
      },
      VastustajaTyyppi.puolustava => {
        'hyokkaysKerroin': 1.597,
        'puolustusKerroin': 1.579,
        'kaksoisuhkaBonus': 1.350,
        'keskustaKerroin': 0.854,
        'hyppyKerroin': 1.350,
      },
      VastustajaTyyppi.tasapainoinen => {
        'hyokkaysKerroin': 1.563,
        'puolustusKerroin': 1.553,
        'kaksoisuhkaBonus': 1.350,
        'keskustaKerroin': 0.912,
        'hyppyKerroin': 1.350,
      },
    };
  }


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

  double get kokonaisVoittoProsentti =>
      pelatutErat == 0 ? 0.0 : (voitot / pelatutErat) * 100.0;

  double get kokonaisTappioProsentti =>
      pelatutErat == 0 ? 0.0 : (tappiot / pelatutErat) * 100.0;

  double get kokonaisTasapeliProsentti =>
      pelatutErat == 0 ? 0.0 : (tasapelit / pelatutErat) * 100.0;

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
    final Map<String, dynamic> sarjoitetutProfiilit = {};
    profiiliPainot.forEach((tyyppi, kartta) {
      sarjoitetutProfiilit[tyyppi.name] = kartta;
    });

    return jsonEncode({
      'versio': 12,
      'nimi': nimi,
      'pelatutErat': pelatutErat,
      'voitot': voitot,
      'tappiot': tappiot,
      'tasapelit': tasapelit,
      'nykyinenTaso': nykyinenTaso,
      'viimeisinVastustajaTyyppi': viimeisinVastustajaTyyppi.name,
      'painot': painot,
      'profiiliPainot': sarjoitetutProfiilit,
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
    final viimeisinTyyppi = VastustajaTyyppi.fromName(
      data['viimeisinVastustajaTyyppi'] as String?,
    );

    final ladatutProfiilit = _oletusProfiiliPainot(null);

    if (tallennettuVersio >= 12 && data['profiiliPainot'] is Map) {
      final raakaProfiilit = data['profiiliPainot'] as Map<String, dynamic>;
      for (final tyyppi in VastustajaTyyppi.values) {
        final raakaKartta = raakaProfiilit[tyyppi.name];
        if (raakaKartta is Map<String, dynamic>) {
          raakaKartta.forEach((k, v) {
            if (ladatutProfiilit[tyyppi]!.containsKey(k)) {
              final double ylaRaja = k == 'keskustaKerroin'
                  ? maxKeskustaKerroin
                  : maxKerroin;
              ladatutProfiilit[tyyppi]![k] = (v as num).toDouble().clamp(
                minKerroin,
                ylaRaja,
              );
            }
          });
        }
      }
    } else if (tallennettuVersio >= 10 && data['painot'] is Map) {
      final raakaPainot = data['painot'] as Map<String, dynamic>;
      for (final tyyppi in VastustajaTyyppi.values) {
        raakaPainot.forEach((k, v) {
          if (ladatutProfiilit[tyyppi]!.containsKey(k)) {
            final double ylaRaja = k == 'keskustaKerroin'
                ? maxKeskustaKerroin
                : maxKerroin;
            ladatutProfiilit[tyyppi]![k] = (v as num).toDouble().clamp(
              minKerroin,
              ylaRaja,
            );
          }
        });
      }
    }

    final raakaTulokset = data['viimeisetTulokset'] as List<dynamic>? ?? [];

    return SeTaMuisti(
      nimi: data['nimi'] as String? ?? 'Oma Se-TÄ',
      pelatutErat: (data['pelatutErat'] as num? ?? 0).toInt(),
      voitot: (data['voitot'] as num? ?? 0).toInt(),
      tappiot: (data['tappiot'] as num? ?? 0).toInt(),
      tasapelit: (data['tasapelit'] as num? ?? 0).toInt(),
      nykyinenTaso: (data['nykyinenTaso'] as num? ?? 0).toInt(),
      viimeisinVastustajaTyyppi: viimeisinTyyppi,
      profiiliPainot: ladatutProfiilit,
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
    Point<int>(0, 1),
    Point<int>(1, 0),
    Point<int>(1, 1),
    Point<int>(1, -1),
  ];

  final Random _satunnainen = Random();
  Map<String, double> _kokeiltavatPainot = {};
  VastustajaTyyppi _aktiivinenTyyppi = VastustajaTyyppi.tasapainoinen;
  double _aktiivinenTutkimisAste = 0.0;

  int _vastustajanKaksoisuhat = 0;
  int _vastustajanHyppyUhat = 0;
  int _vastustajanKeskustaSiirrot = 0;
  int _vastustajanSiirrotYhteensa = 0;
  int _vastustajanVahvatUhat = 0;

  int _omatKaksoisuhat = 0;
  int _omatHyppyUhat = 0;
  int _omatNeljanSuorat = 0;
  int _vastustajanNeljanSuorat = 0;

  VastustajaTyyppi get aktiivinenVastustajaTyyppi => _aktiivinenTyyppi;
  void aloitaEra({VastustajaTyyppi? oletusTyyppi, bool kirjaaLokiin = true}) {
    _kokeiltavatPainot = {};
    _aktiivinenTyyppi = VastustajaTyyppi.tasapainoinen;
    _aktiivinenTutkimisAste = 0.0;

    _vastustajanKaksoisuhat = 0;
    _vastustajanHyppyUhat = 0;
    _vastustajanKeskustaSiirrot = 0;
    _vastustajanSiirrotYhteensa = 0;
    _vastustajanVahvatUhat = 0;
    _omatKaksoisuhat = 0;
    _omatHyppyUhat = 0;
    _omatNeljanSuorat = 0;
    _vastustajanNeljanSuorat = 0;
    if (kirjaaLokiin) {
      PeliLoki.kirjaa(
        'ERÄ',
        'Aloitettu • Lähtöprofiili: ${_aktiivinenTyyppi.nimi}',
      );
    }
  }

  void _alustaKokeiltavatPainot(SeTaMuisti muisti, VastustajaTyyppi tyyppi) {
    _aktiivinenTyyppi = tyyppi;
    _kokeiltavatPainot = Map<String, double>.from(
      muisti.haeProfiilinPainot(tyyppi),
    );
    if (_aktiivinenTutkimisAste > 0) {
      _kokeiltavatPainot.updateAll((key, val) {
        final muutos =
            (_satunnainen.nextDouble() - 0.5) * _aktiivinenTutkimisAste;
        final double ylaRaja = key == 'keskustaKerroin'
            ? SeTaMuisti.maxKeskustaKerroin
            : SeTaMuisti.maxKerroin;
        return (val + muutos).clamp(SeTaMuisti.minKerroin, ylaRaja);
      });
    }
  }

  VastustajaTyyppi _tunnistaVastustajaTyyppi(VastustajaTyyppi nykyinen) {
    if (nykyinen == VastustajaTyyppi.aggressiivinen) {
      return nykyinen;
    }
    if (_vastustajanSiirrotYhteensa < 6 || _vastustajanSiirrotYhteensa > 22) {
      return nykyinen;
    }
    final double uhkaSuhde =
        _vastustajanVahvatUhat / _vastustajanSiirrotYhteensa;
    final double hyppySuhde =
        _vastustajanHyppyUhat / _vastustajanSiirrotYhteensa;

    if (_vastustajanKaksoisuhat >= 1 ||
        uhkaSuhde >= 0.42 ||
        hyppySuhde >= 0.25) {
      return VastustajaTyyppi.aggressiivinen;
    }
    if (uhkaSuhde <= 0.16 &&
        _vastustajanKaksoisuhat == 0 &&
        _vastustajanHyppyUhat == 0 &&
        _vastustajanSiirrotYhteensa >= 7) {
      return VastustajaTyyppi.puolustava;
    }
    return nykyinen;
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
    final bool onHyppy = _onkoHyppyUhkaRuudussa(
      lauta,
      siirto.x,
      siirto.y,
      vastustajaMerkki,
    );

    if (uhat >= 2) {
      _vastustajanKaksoisuhat++;
    }
    if (uhat >= 1 || onHyppy) {
      _vastustajanVahvatUhat++;
    }
    if (onHyppy) {
      _vastustajanHyppyUhat++;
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

  Map<String, double> _haeMukautetutPainot(int siirtojaLaudalla) {
    final mukautetut = Map<String, double>.from(_kokeiltavatPainot);

    if (siirtojaLaudalla > 14) {
      final double loppupeliAste = ((siirtojaLaudalla - 14) / 24.0).clamp(
        0.0,
        1.0,
      );
      final double keskustaKerroinNyt =
          mukautetut['keskustaKerroin']! * (1.0 - 0.62 * loppupeliAste);
      mukautetut['keskustaKerroin'] = max(0.35, keskustaKerroinNyt);
    }

    if (_aktiivinenTyyppi == VastustajaTyyppi.aggressiivinen) {
      mukautetut['puolustusKerroin'] = (mukautetut['puolustusKerroin']! * 1.12)
          .clamp(SeTaMuisti.minKerroin, SeTaMuisti.maxKerroin);
      mukautetut['kaksoisuhkaBonus'] = (mukautetut['kaksoisuhkaBonus']! * 1.18)
          .clamp(SeTaMuisti.minKerroin, SeTaMuisti.maxKerroin);
      mukautetut['hyppyKerroin'] = (mukautetut['hyppyKerroin']! * 1.12).clamp(
        SeTaMuisti.minKerroin,
        SeTaMuisti.maxKerroin,
      );
    } else if (_aktiivinenTyyppi == VastustajaTyyppi.puolustava &&
        siirtojaLaudalla >= 8) {
      mukautetut['hyokkaysKerroin'] = (mukautetut['hyokkaysKerroin']! * 1.14)
          .clamp(SeTaMuisti.minKerroin, SeTaMuisti.maxKerroin);
      mukautetut['kaksoisuhkaBonus'] = (mukautetut['kaksoisuhkaBonus']! * 1.15)
          .clamp(SeTaMuisti.minKerroin, SeTaMuisti.maxKerroin);
    }

    if (siirtojaLaudalla >= 26) {
      mukautetut['hyppyKerroin'] = (mukautetut['hyppyKerroin']! * 1.15).clamp(
        SeTaMuisti.minKerroin,
        SeTaMuisti.maxKerroin,
      );
      mukautetut['kaksoisuhkaBonus'] = (mukautetut['kaksoisuhkaBonus']! * 1.15)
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
    bool kirjaaLokiin = true,
    bool kaytaVcf = true,
    bool kaytaAlphaBeta = true,
  }) {
    if (_kokeiltavatPainot.isEmpty) {
      _aktiivinenTutkimisAste =
          tutkimisAste ??
          ((muisti.tappioProsentti / 100.0) * 0.18).clamp(0.01, 0.18);
      _alustaKokeiltavatPainot(muisti, _aktiivinenTyyppi);
    } else {
      final VastustajaTyyppi tarkistettuTyyppi = _tunnistaVastustajaTyyppi(
        _aktiivinenTyyppi,
      );
      if (tarkistettuTyyppi != _aktiivinenTyyppi) {
        if (kirjaaLokiin) {
          PeliLoki.kirjaa(
            'TUNNISTUS',
            '${_aktiivinenTyyppi.nimi} -> ${tarkistettuTyyppi.nimi} '
                '(siirrot: $_vastustajanSiirrotYhteensa, kaksois: $_vastustajanKaksoisuhat, hypyt: $_vastustajanHyppyUhat)',
          );
        }
        _alustaKokeiltavatPainot(muisti, tarkistettuTyyppi);
        muisti.viimeisinVastustajaTyyppi = tarkistettuTyyppi;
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
      const keskusta = Point<int>(koko ~/ 2, koko ~/ 2);
      if (kirjaaLokiin) {
        PeliLoki.kirjaa(
          'SIIRTO',
          'Se-TÄ -> (${keskusta.x},${keskusta.y}) [Avaus keskustaan]',
        );
      }
      return keskusta;
    }

    ehdokkaat.sort((a, b) => b.arvo.compareTo(a.arvo));

    Point<int> valittuSiirto;

    if (ehdokkaat.first.arvo >= 90000.0) {
      final pakkoEhdokkaat =
          ehdokkaat.where((e) => e.arvo >= 90000.0).toList();
      if (pakkoEhdokkaat.length == 1) {
        valittuSiirto = pakkoEhdokkaat.first.piste;
      } else {
        double parasPakkoArvo = -double.infinity;
        valittuSiirto = pakkoEhdokkaat.first.piste;
        for (final ehdokas in pakkoEhdokkaat) {
          lauta[ehdokas.piste.x][ehdokas.piste.y] = omaMerkki;
          final double arvo = _alphaBeta3Siirtoa(
            lauta,
            omaMerkki,
            vastustaja,
            ehdokas.arvo,
            parasPakkoArvo,
            aktiivisetPainot,
          );
          lauta[ehdokas.piste.x][ehdokas.piste.y] = '';
          if (arvo > parasPakkoArvo) {
            parasPakkoArvo = arvo;
            valittuSiirto = ehdokas.piste;
          }
        }
      }
      _kirjaaOmaTaktinenSiirto(lauta, valittuSiirto, omaMerkki);
      if (kirjaaLokiin) {
        PeliLoki.kirjaa(
          'SIIRTO',
          'Se-TÄ -> (${valittuSiirto.x},${valittuSiirto.y}) [Suora 5 / pakkoesto]',
        );
      }
      return valittuSiirto;
    }

    if (kaytaVcf) {
      final Point<int>? omaVcf = _etsiVcfVoitto(lauta, omaMerkki, vastustaja, 8);
      if (omaVcf != null) {
        _kirjaaOmaTaktinenSiirto(lauta, omaVcf, omaMerkki);
        if (kirjaaLokiin) {
          PeliLoki.kirjaa(
            'SIIRTO',
            'Se-TÄ -> (${omaVcf.x},${omaVcf.y}) [VCF-voitto]',
          );
        }
        return omaVcf;
      }
    }

    final double omaSuoraUhka = _arvioiSuunnatJaHypyt(
      lauta,
      ehdokkaat.first.piste.x,
      ehdokkaat.first.piste.y,
      omaMerkki,
      aktiivisetPainot['hyppyKerroin']!,
    );
    final double vastSuoraUhka = _arvioiSuunnatJaHypyt(
      lauta,
      ehdokkaat.first.piste.x,
      ehdokkaat.first.piste.y,
      vastustaja,
      aktiivisetPainot['hyppyKerroin']!,
    );
    if (omaSuoraUhka >= 19000.0 || vastSuoraUhka >= 19000.0) {
      valittuSiirto = ehdokkaat.first.piste;
      _kirjaaOmaTaktinenSiirto(lauta, valittuSiirto, omaMerkki);
      if (kirjaaLokiin) {
        PeliLoki.kirjaa(
          'SIIRTO',
          'Se-TÄ -> (${valittuSiirto.x},${valittuSiirto.y}) [Avoin 4 / torjunta]',
        );
      }
      return valittuSiirto;
    }


    if (kaytaVcf) {
      final Point<int>? vastVcf = _etsiVcfVoitto(lauta, vastustaja, omaMerkki, 6);
      if (vastVcf != null) {
        lauta[vastVcf.x][vastVcf.y] = omaMerkki;
        final bool suoraEstoToimii =
            _etsiVcfVoitto(lauta, vastustaja, omaMerkki, 6) == null;
        lauta[vastVcf.x][vastVcf.y] = '';

        if (suoraEstoToimii) {
          _kirjaaOmaTaktinenSiirto(lauta, vastVcf, omaMerkki);
          if (kirjaaLokiin) {
            PeliLoki.kirjaa(
              'TORJUNTA',
              'Se-TÄ -> (${vastVcf.x},${vastVcf.y}) [Esti vastustajan VCF]',
            );
          }
          return vastVcf;
        }

        final int estoTutkittavat = min(8, ehdokkaat.length);
        for (int i = 0; i < estoTutkittavat; i++) {
          final Point<int> ehdokas = ehdokkaat[i].piste;
          lauta[ehdokas.x][ehdokas.y] = omaMerkki;
          final bool katkaisee =
              _etsiVcfVoitto(lauta, vastustaja, omaMerkki, 6) == null;
          lauta[ehdokas.x][ehdokas.y] = '';
          if (katkaisee) {
            _kirjaaOmaTaktinenSiirto(lauta, ehdokas, omaMerkki);
            if (kirjaaLokiin) {
              PeliLoki.kirjaa(
                'TORJUNTA',
                'Se-TÄ -> (${ehdokas.x},${ehdokas.y}) [Vastahyökkäys katkaisi VCF:n]',
              );
            }
            return ehdokas;
          }
        }
        _kirjaaOmaTaktinenSiirto(lauta, vastVcf, omaMerkki);
        if (kirjaaLokiin) {
          PeliLoki.kirjaa(
            'TORJUNTA',
            'Se-TÄ -> (${vastVcf.x},${vastVcf.y}) [VCF-hätätorjunta]',
          );
        }
        return vastVcf;
      }
    }

    if (!kaytaAlphaBeta) {
      valittuSiirto = ehdokkaat.first.piste;
      if (onOpetus && ehdokkaat.length >= 2 && ehdokkaat.first.arvo > 0) {
        final double r = _satunnainen.nextDouble();
        if (r < 0.25 && ehdokkaat[1].arvo > ehdokkaat.first.arvo * 0.75) {
          valittuSiirto = ehdokkaat[1].piste;
        } else if (ehdokkaat.length >= 3 &&
            r < 0.35 &&
            ehdokkaat[2].arvo > ehdokkaat.first.arvo * 0.68) {
          valittuSiirto = ehdokkaat[2].piste;
        }
      }
      _kirjaaOmaTaktinenSiirto(lauta, valittuSiirto, omaMerkki);
      return valittuSiirto;
    }

    final bool onLoppupeli = siirtojaLaudalla >= 175;
    final int tutkittavat = min(onLoppupeli ? 10 : 6, ehdokkaat.length);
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

    valittuSiirto = arvioidut.first.piste;

    if (onOpetus && arvioidut.length >= 2 && arvioidut.first.arvo > 0) {
      final double r = _satunnainen.nextDouble();
      final double virheRaja1 = kaytaVcf ? 0.20 : 0.42;
      final double virheRaja2 = kaytaVcf ? 0.25 : 0.58;
      if (r < virheRaja1 && arvioidut[1].arvo > arvioidut.first.arvo * 0.60) {
        valittuSiirto = arvioidut[1].piste;
      } else if (arvioidut.length >= 3 &&
          r < virheRaja2 &&
          arvioidut[2].arvo > arvioidut.first.arvo * 0.50) {
        valittuSiirto = arvioidut[2].piste;
      }
    }


    _kirjaaOmaTaktinenSiirto(lauta, valittuSiirto, omaMerkki);
    if (kirjaaLokiin) {
      PeliLoki.kirjaa(
        'SIIRTO',
        'Se-TÄ -> (${valittuSiirto.x},${valittuSiirto.y}) '
            '[AlphaBeta: ${arvioidut.first.arvo.toStringAsFixed(0)} | Profiili: ${_aktiivinenTyyppi.nimi}]',
      );
    }
    return valittuSiirto;
  }

  void _kirjaaOmaTaktinenSiirto(
    List<List<String>> lauta,
    Point<int> siirto,
    String omaMerkki,
  ) {
    if (_laskeUhatRuudussa(lauta, siirto.x, siirto.y, omaMerkki) >= 2) {
      _omatKaksoisuhat++;
    }
    if (_onkoHyppyUhkaRuudussa(lauta, siirto.x, siirto.y, omaMerkki)) {
      _omatHyppyUhat++;
    }
  }

  double _alphaBeta3Siirtoa(
    List<List<String>> lauta,
    String omaMerkki,
    String vastustaja,
    double omaPerusArvo,
    double alpha,
    Map<String, double> aktiivisetPainot,
  ) {
    final List<({Point<int> piste, double arvo})> vastEhdokkaat = [];
    int tyhjia = 0;

    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        if (lauta[r][s] != '') continue;
        tyhjia++;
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

    if (vastEhdokkaat.isEmpty) {
      if (tyhjia == 0) {
        final int omatNeloset = _laskeKokoLaudanNeloset(lauta, omaMerkki);
        final int vastNeloset = _laskeKokoLaudanNeloset(lauta, vastustaja);
        return omaPerusArvo + (omatNeloset - vastNeloset) * 4000.0;
      }
      return omaPerusArvo;
    }
    vastEhdokkaat.sort((a, b) => b.arvo.compareTo(a.arvo));

    if (vastEhdokkaat.first.arvo >= 90000.0) return -95000.0;
    if (vastEhdokkaat.first.arvo >= 18000.0) return omaPerusArvo - 45000.0;

    final int vastTutkittavat = min(tyhjia <= 50 ? 5 : 3, vastEhdokkaat.length);
    double huonoinTulos = double.infinity;

    for (int j = 0; j < vastTutkittavat; j++) {
      final vSiirto = vastEhdokkaat[j];
      lauta[vSiirto.piste.x][vSiirto.piste.y] = vastustaja;

      double omaJatkoMax = 0.0;
      for (int r = 0; r < koko; r++) {
        for (int s = 0; s < koko; s++) {
          if (lauta[r][s] != '') continue;
          if (!_onkoNaapureita(lauta, r, s, 2)) continue;
          final double jatko = _arvioiRuutuKokonaisuus(
            lauta,
            r,
            s,
            omaMerkki,
            vastustaja,
            aktiivisetPainot,
          );
          if (jatko > omaJatkoMax) omaJatkoMax = jatko;
        }
      }

      double nelosEroBonus = 0.0;
      if (tyhjia <= 55) {
        final int omatNeloset = _laskeKokoLaudanNeloset(lauta, omaMerkki);
        final int vastNeloset = _laskeKokoLaudanNeloset(lauta, vastustaja);
        nelosEroBonus = (omatNeloset - vastNeloset) * 2600.0;
      }

      lauta[vSiirto.piste.x][vSiirto.piste.y] = '';
      final double tilanneArvo =
          omaPerusArvo -
          (vSiirto.arvo * 0.72) +
          (omaJatkoMax * 0.32) +
          nelosEroBonus;
      if (tilanneArvo < huonoinTulos) {
        huonoinTulos = tilanneArvo;
      }
      if (huonoinTulos <= alpha) {
        break;
      }
    }
    return huonoinTulos;
  }

  int _laskeKokoLaudanNeloset(List<List<String>> lauta, String merkki) {
    int lukumaara = 0;
    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        if (lauta[r][s] != merkki) continue;
        for (final suunta in suunnat) {
          final int dr = suunta.x;
          final int ds = suunta.y;
          final int edR = r - dr;
          final int edS = s - ds;
          if (_onLaudalla(edR, edS) && lauta[edR][edS] == merkki) continue;
          int pituus = 0;
          int nr = r;
          int ns = s;
          while (_onLaudalla(nr, ns) && lauta[nr][ns] == merkki) {
            pituus++;
            nr += dr;
            ns += ds;
          }
          if (pituus >= 4) lukumaara++;
        }
      }
    }
    return lukumaara;
  }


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
    if (omatUhat >= 2) kaksoisuhka += 4100.0 * painot['kaksoisuhkaBonus']!;
    if (vastUhat >= 2) kaksoisuhka += 3300.0 * painot['kaksoisuhkaBonus']!;
    final etaisyys = (r - koko ~/ 2).abs() + (s - koko ~/ 2).abs();
    final double keskusta =
        max(0, (14 - etaisyys) * 14.0) * painot['keskustaKerroin']!;

    double loppupeliNeloset = 0.0;
    int merkkejaLaudalla = 0;
    for (int rr = 0; rr < koko; rr++) {
      for (int ss = 0; ss < koko; ss++) {
        if (lauta[rr][ss] != '') merkkejaLaudalla++;
      }
    }
    if (merkkejaLaudalla >= 125) {
      final double omaKerroin = merkkejaLaudalla >= 165 ? 1900.0 : 950.0;
      final double vastKerroin = merkkejaLaudalla >= 165 ? 1750.0 : 850.0;
      final int omatUudet = _laskeUudetNeljanSuorat(lauta, r, s, omaMerkki);
      final int vastUudet = _laskeUudetNeljanSuorat(lauta, r, s, vastustaja);
      loppupeliNeloset += omatUudet * omaKerroin;
      loppupeliNeloset += vastUudet * vastKerroin;
    }


    return hyokkays + puolustus + kaksoisuhka + keskusta + loppupeliNeloset;
  }


  void opiErasta(
    SeTaMuisti muisti, {
    required int tulos,
    double oppimisPaino = 1.0,
    bool kirjaaLokiin = true,
  }) {
    final VastustajaTyyppi kohdeProfiili = _aktiivinenTyyppi;
    muisti.viimeisinVastustajaTyyppi = kohdeProfiili;
    final Map<String, double> profiiliKartta = muisti.haeProfiilinPainot(
      kohdeProfiili,
    );
    muisti.pelatutErat++;
    if (tulos > 0) {
      muisti.voitot++;
    } else if (tulos < 0) {
      muisti.tappiot++;
    } else {
      muisti.tasapelit++;
      final int nelostenEro = _omatNeljanSuorat - _vastustajanNeljanSuorat;
      if (nelostenEro > 0 && _kokeiltavatPainot.isNotEmpty) {
        final double oppimisNopeus = 0.06 * oppimisPaino;
        profiiliKartta.forEach((key, vanhaArvo) {
          final kokeiltuArvo = _kokeiltavatPainot[key] ?? vanhaArvo;
          final ero = kokeiltuArvo - vanhaArvo;
          final double ylaRaja = key == 'keskustaKerroin'
              ? SeTaMuisti.maxKeskustaKerroin
              : SeTaMuisti.maxKerroin;
          profiiliKartta[key] = (vanhaArvo + (ero * oppimisNopeus)).clamp(
            SeTaMuisti.minKerroin,
            ylaRaja,
          );
        });
      } else if (nelostenEro < 0) {
        profiiliKartta['puolustusKerroin'] =
            (profiiliKartta['puolustusKerroin']! + 0.01 * oppimisPaino).clamp(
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
      profiiliKartta.forEach((key, vanhaArvo) {
        final kokeiltuArvo = _kokeiltavatPainot[key] ?? vanhaArvo;
        final ero = kokeiltuArvo - vanhaArvo;
        final double ylaRaja = key == 'keskustaKerroin'
            ? SeTaMuisti.maxKeskustaKerroin
            : SeTaMuisti.maxKerroin;
        profiiliKartta[key] = (vanhaArvo + (ero * oppimisNopeus)).clamp(
          SeTaMuisti.minKerroin,
          ylaRaja,
        );
      });
      if (_omatKaksoisuhat >= 1) {
        profiiliKartta['kaksoisuhkaBonus'] =
            (profiiliKartta['kaksoisuhkaBonus']! + 0.015 * oppimisPaino).clamp(
              SeTaMuisti.minKerroin,
              SeTaMuisti.maxKerroin,
            );
      }
      if (_omatHyppyUhat >= 1) {
        profiiliKartta['hyppyKerroin'] =
            (profiiliKartta['hyppyKerroin']! + 0.015 * oppimisPaino).clamp(
              SeTaMuisti.minKerroin,
              SeTaMuisti.maxKerroin,
            );
      }
    } else if (tulos < 0 && _vastustajanSiirrotYhteensa > 0) {
      final double kerroin = oppimisPaino;
      if (_vastustajanKaksoisuhat >= 1 || _vastustajanSiirrotYhteensa >= 12) {
        profiiliKartta['kaksoisuhkaBonus'] =
            (profiiliKartta['kaksoisuhkaBonus']! + 0.025 * kerroin).clamp(
              SeTaMuisti.minKerroin,
              SeTaMuisti.maxKerroin,
            );
        profiiliKartta['hyppyKerroin'] =
            (profiiliKartta['hyppyKerroin']! + 0.025 * kerroin).clamp(
              SeTaMuisti.minKerroin,
              SeTaMuisti.maxKerroin,
            );
      }
      if (_vastustajanSiirrotYhteensa < 12 &&
          _vastustajanKeskustaSiirrot / _vastustajanSiirrotYhteensa > 0.45) {
        profiiliKartta['keskustaKerroin'] =
            (profiiliKartta['keskustaKerroin']! + 0.015 * kerroin).clamp(
              SeTaMuisti.minKerroin,
              SeTaMuisti.maxKeskustaKerroin,
            );
      }
      if (profiiliKartta['puolustusKerroin']! <=
          profiiliKartta['hyokkaysKerroin']!) {
        profiiliKartta['puolustusKerroin'] =
            (profiiliKartta['puolustusKerroin']! + 0.02 * kerroin).clamp(
              SeTaMuisti.minKerroin,
              SeTaMuisti.maxKerroin,
            );
      } else {
        profiiliKartta['hyokkaysKerroin'] =
            (profiiliKartta['hyokkaysKerroin']! + 0.02 * kerroin).clamp(
              SeTaMuisti.minKerroin,
              SeTaMuisti.maxKerroin,
            );
      }
    }
    _normalisoiPainot(profiiliKartta);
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
    if (kirjaaLokiin) {
      PeliLoki.kirjaa(
        'OPETUS',
        'Tulos: $tulos • Profiili: ${kohdeProfiili.nimi} • '
            'H:${profiiliKartta['hyokkaysKerroin']!.toStringAsFixed(2)} '
            'P:${profiiliKartta['puolustusKerroin']!.toStringAsFixed(2)} '
            'K:${profiiliKartta['kaksoisuhkaBonus']!.toStringAsFixed(2)} '
            'Hy:${profiiliKartta['hyppyKerroin']!.toStringAsFixed(2)}',
      );
    }
  }

  void _normalisoiPainot(Map<String, double> painot) {
    if (painot.isEmpty) return;
    final double summa = painot.values.fold(0.0, (a, b) => a + b);
    final double nykyinenKa = summa / painot.length;
    if (nykyinenKa <= 0) return;
    final double suhde = SeTaMuisti.tavoiteKeskiarvo / nykyinenKa;
    painot.updateAll((key, val) {
      final double alaRaja =
          (key == 'hyokkaysKerroin' || key == 'puolustusKerroin')
          ? 1.42
          : SeTaMuisti.minKerroin;
      final double ylaRaja = switch (key) {
        'keskustaKerroin' => SeTaMuisti.maxKeskustaKerroin,
        'hyppyKerroin' || 'kaksoisuhkaBonus' => 1.35,
        _ => SeTaMuisti.maxKerroin,
      };
      return (val * suhde).clamp(alaRaja, ylaRaja);
    });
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
      final int dr = suunta.x;
      final int ds = suunta.y;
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
        pisteet += (avoimet == 2) ? 20000.0 : (avoimet == 1 ? 4500.0 : 520.0);
      } else if (maara == 3) {
        pisteet += (avoimet == 2) ? 2850.0 : (avoimet == 1 ? 450.0 : 0.0);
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
      final int dr = suunta.x;
      final int ds = suunta.y;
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

  bool _onkoHyppyUhkaRuudussa(
    List<List<String>> lauta,
    int rivi,
    int sarake,
    String merkki,
  ) {
    for (final suunta in suunnat) {
      final int dr = suunta.x;
      final int ds = suunta.y;
      int maara = 1;
      int r = rivi + dr;
      int s = sarake + ds;
      while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
        maara++;
        r += dr;
        s += ds;
      }
      final bool etuAuki = _onLaudalla(r, s) && lauta[r][s] == '';
      int etuHyppy = 0;
      if (etuAuki) {
        int hr = r + dr;
        int hs = s + ds;
        while (_onLaudalla(hr, hs) && lauta[hr][hs] == merkki) {
          etuHyppy++;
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
      int takaHyppy = 0;
      if (takaAuki) {
        int hr = r - dr;
        int hs = s - ds;
        while (_onLaudalla(hr, hs) && lauta[hr][hs] == merkki) {
          takaHyppy++;
          hr -= dr;
          hs -= ds;
        }
      }
      final int parasHyppy = max(etuHyppy, takaHyppy);
      if (parasHyppy > 0 && maara + parasHyppy >= 3) {
        return true;
      }
    }
    return false;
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
      final int dr = suunta.x;
      final int ds = suunta.y;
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

  int _laskeUudetNeljanSuorat(
    List<List<String>> lauta,
    int rivi,
    int sarake,
    String merkki,
  ) {
    int uudetNeloset = 0;
    for (final suunta in suunnat) {
      final int dr = suunta.x;
      final int ds = suunta.y;

      int etu = 0;
      int r = rivi + dr;
      int s = sarake + ds;
      while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
        etu++;
        r += dr;
        s += ds;
      }

      int taka = 0;
      r = rivi - dr;
      s = sarake - ds;
      while (_onLaudalla(r, s) && lauta[r][s] == merkki) {
        taka++;
        r -= dr;
        s -= ds;
      }

      final int yhteensa = 1 + etu + taka;
      // Uusi 4:n suora syntyy vain, jos kumpikaan puoli ei ollut jo >= 4
      if (yhteensa >= 4 && etu < 4 && taka < 4) {
        uudetNeloset++;
      }
    }
    return uudetNeloset;
  }


  bool _onLaudalla(int r, int s) => r >= 0 && r < koko && s >= 0 && s < koko;
}
