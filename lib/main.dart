import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart'; 
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'aija_tekoaly.dart';
import 'kehittaja_dialogi.dart';
import 'pelilauta_widget.dart';
import 'retro_aanet.dart';
import 'seta_tekoaly.dart';
import 'pelaaja_analyysi.dart';
import 'valikko_tausta.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const AijaShakkiApp());
}

class AijaShakkiApp extends StatelessWidget {
  const AijaShakkiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ÄijäShakki',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        scaffoldBackgroundColor: const Color(0xFFF4F6FA),
      ),
      home: const AijaShakkiPeli(),
    );
  }
}

class AijaShakkiPeli extends StatefulWidget {
  const AijaShakkiPeli({super.key});

  @override
  State<AijaShakkiPeli> createState() => _AijaShakkiPeliState();
}

class _AijaShakkiPeliState extends State<AijaShakkiPeli> {
  static const int koko = AijaTekoaly.koko;
  static const double otteluVoittoRaja = 3.0;
  static const String _seTaTallennusAvain = 'oma_seta_muisti_v1';
  static const String _tasoTallennusAvain = 'pelaaja_avattu_taso_v1';

  bool _automaattiZoomPaalla = true;
  bool _koordinaatitPaalla = false;

  // null = valikko
  // 0 = Harjoittelu, 5 = Haastaja (5 min), 3 = Mestari (3 min), -2 = Suurmestari (Se-TÄ)
  // -1 = Kehittäjätilan Äijä vs. Se-TÄ
  int? _valittuAikaMin;

  // 1 = Harjoittelu + Haastaja auki
  // 2 = Mestari avattu (voitto Haastajasta)
  // 3 = Suurmestari avattu (voitto Mestarista)
  int _avattuTaso = 1;

  // Salaisen kehittäjävalikon laskuri (5 napautusta otsikkoon 3 sekunnin sisällä)
  int _salainenNapautusLaskuri = 0;
  DateTime? _viimeisinOtsikkoNapautus;
  bool _kehittajaNappiNakyvissa = false;

  late List<List<String>> _lauta;
  List<Point<int>> _voittorivi = [];
  List<Point<int>> _uhkaRivi = [];
  bool _onkoVakavaUhka = false;
  Point<int>? _viimeisinSiirto;

  String _tilaTeksti = 'Sinun vuorosi (X)';
  String? _aijanKommentti;
  bool _kierrosLoppu = false;
  bool _otteluLoppu = false;
  bool _tietokoneMiettii = false;
  bool _pelaajaAloittaa = true;

  double _pelaajanPisteet = 0.0;
  double _aijanPisteet = 0.0;

  Timer? _ajastin;
  int _jaljellaOlevaAika = 300;
  bool _aikaLoppunut = false;

  final Random _satunnainen = Random();
  final RetroAanet _aanet = RetroAanet();
  final AijaTekoaly _tekoaly = AijaTekoaly();
  final SeTaTekoaly _seTaTekoaly = SeTaTekoaly();
  SeTaMuisti _seTaMuisti = SeTaMuisti();
  final OtteluTilastoKeraaja _tilastoKeraaja = OtteluTilastoKeraaja();
  bool _seTaOdottaaKaynnistysta = false;

  bool get _onkoSeTaTila => _valittuAikaMin == -1;
  bool get _onkoSuurmestari => _valittuAikaMin == -2;
  bool get _onkoHarjoittelu => _valittuAikaMin == 0;
  bool get _onkoTaso2Tai3 => _valittuAikaMin == 5 || _valittuAikaMin == 3;

  final GlobalKey<PelilautaWidgetState> _lautaKey = GlobalKey();

  static const _alkuKommentit = [
    'Tervetuloa harjoittelemaan! Tässä ei ole kiirettä, yritä saada viisi X-merkkiä suoraan tai vinoon!',
    'Hienoa! Tässä pelissä ei ole aikarajaa. Mieti rauhassa mihin laitat merkkisi!',
    'Aloitetaan! Viisi omaa merkkiä vaakaan, pystyyn tai vinoon tuo voiton.',
  ];

  static const _vinkkiKommentit = [
    'Hienosti pelattu! Yritä jatkaa omaa riviäsi kohti viittä suoraan tai vinoon.',
    'Hyvä siirto! Katso mihin suuntaan saat rakennettua pitkän rivin.',
    'Tosi hyvä! Sinulla on jo hieno alku, jatka samaan malliin!',
  ];

  static const _uhkaaKommentit = [
    'Oho, tarkkana sai olla! Hyvin rakennettu rivi sinulta!',
    'Melkein pääsit yllättämään! Hienosti pelattu.',
    'Vau, kova paine päällä! Pakko oli tukkia tuo väli.',
  ];
  void _naytaKehitysAnalyysiJosTappio() {
    if (!_onkoTaso2Tai3) return;
    final pisteet =
        '${_muotoilePisteet(_pelaajanPisteet)}–${_muotoilePisteet(_aijanPisteet)}';
    final taso = _valittuAikaMin == 5
        ? 'Haastaja (Taso 2)'
        : 'Mestari (Taso 3)';
    final raportti = _tilastoKeraaja.muodostaKehitysRaportti(
      tasoNimi: taso,
      lopputulosPisteet: pisteet,
    );
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => KehittamiskohdeDialogi(raportti: raportti),
      );
    });
  }

  void _naytaSuurmestariAnalyysiJosVoitto() {
    if (!_onkoSuurmestari) return;
    final pisteet =
        '${_muotoilePisteet(_pelaajanPisteet)}–${_muotoilePisteet(_aijanPisteet)}';
    final raportti = _tilastoKeraaja.muodostaRaportti(
      lopputulosPisteet: pisteet,
      seTanErat: _seTaMuisti.pelatutErat,
    );
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => SuurmestariAnalyysiDialogi(raportti: raportti),
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _lauta = List.generate(koko, (_) => List.filled(koko, ''));
    _lataaTallennetutTiedot();
  }

  @override
  void dispose() {
    _ajastin?.cancel();
    _aanet.dispose();
    super.dispose();
  }

  Future<void> _lataaTallennetutTiedot() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_seTaTallennusAvain);
    final tallennettuTaso = prefs.getInt(_tasoTallennusAvain) ?? 1;

    if (mounted) {
      setState(() {
        _avattuTaso = tallennettuTaso.clamp(1, 3);
        if (jsonStr != null && jsonStr.isNotEmpty) {
          try {
            _seTaMuisti = SeTaMuisti.fromJsonString(jsonStr);
          } catch (_) {}
        }
      });
    }
  }

  Future<void> _tallennaSeTaMuisti() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_seTaTallennusAvain, _seTaMuisti.toJsonString());
  }

  Future<void> _tallennaAvattuTaso(int uusiTaso) async {
    if (uusiTaso <= _avattuTaso) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_tasoTallennusAvain, uusiTaso);
    if (mounted) {
      setState(() {
        _avattuTaso = uusiTaso;
      });
    }
  }

  Future<void> _nollaaSeTaMuisti() async {
    _aanet.soitaNappi();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_seTaTallennusAvain);
    if (mounted) {
      setState(() {
        _seTaMuisti = SeTaMuisti();
      });
    }
  }

  Future<void> _nollaaPelaajanEdistyminen() async {
    _aanet.soitaNappi();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_tasoTallennusAvain, 1);
    if (mounted) {
      setState(() {
        _avattuTaso = 1;
      });
    }
  }

  void _kasitteleSalainenOtsikkoNapautus() {
    final nyt = DateTime.now();
    if (_viimeisinOtsikkoNapautus == null ||
        nyt.difference(_viimeisinOtsikkoNapautus!).inSeconds > 3) {
      _salainenNapautusLaskuri = 1;
    } else {
      _salainenNapautusLaskuri++;
    }
    _viimeisinOtsikkoNapautus = nyt;

    if (_salainenNapautusLaskuri >= 5) {
      _salainenNapautusLaskuri = 0;
      _aanet.soitaNappi();
      _tallennaAvattuTaso(3);
      setState(() {
        _avattuTaso = 3;
        _kehittajaNappiNakyvissa = true;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Salainen koodi: kaikki tasot ja Kehittäjävalikko avattu!',
            ),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _avaaKehittajaValikko() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => KehittajaDialogi(
        seTaMuisti: _seTaMuisti,
        haeTuoreMuisti: () => _seTaMuisti,
        avattuTaso: _avattuTaso,
        onOpetaSeTa: _opetaSeTaTaustalla,
        onLokitettuOttelu: _ajaLokitettuOttelu,
        onNollaaSeTa: _nollaaSeTaMuisti,
        onNollaaEdistyminen: _nollaaPelaajanEdistyminen,
        onPaivitaSeTaMuisti: (uusiMuisti) async {
          setState(() {
            _seTaMuisti = uusiMuisti;
          });
          await _tallennaSeTaMuisti();
        },
      ),
    );
  }

  Future<String> _ajaLokitettuOttelu(
    OpetusVastustaja vastustaja, {
    double? otteluVoittoTavoite,
  }) async {
    final OpetusVastustaja kohde = vastustaja == OpetusVastustaja.kaikki
        ? OpetusVastustaja.aija
        : vastustaja;

    PeliLoki.tyhjenna();
    PeliLoki.kaytossa = true;
    final String muoto = otteluVoittoTavoite == null
        ? '1 lokitettu erä'
        : '${otteluVoittoTavoite.toInt()} voiton ottelu';
    PeliLoki.kirjaa('OTTELU', '$muoto • Vastustaja: ${kohde.kuvaus}');

    final SeTaTekoaly sparrausTekoaly = SeTaTekoaly();
    final aggressiivinenTaTi = SeTaMuisti(
      nimi: 'Aggressiivinen TÄ-ti',
      painot: {
        'hyokkaysKerroin': 1.55,
        'puolustusKerroin': 1.10,
        'kaksoisuhkaBonus': 1.60,
        'keskustaKerroin': 1.75,
        'hyppyKerroin': 1.45,
      },
    );
    final puolustavaMummo = SeTaMuisti(
      nimi: 'Puolustava Mummo',
      painot: {
        'hyokkaysKerroin': 1.00,
        'puolustusKerroin': 1.65,
        'kaksoisuhkaBonus': 1.25,
        'keskustaKerroin': 1.90,
        'hyppyKerroin': 1.05,
      },
    );

    double seTaPisteet = 0.0;
    double vastustajaPisteet = 0.0;
    bool vastustajaAloittaa = true;
    int eraNro = 0;

    while (true) {
      eraNro++;
      PeliLoki.kirjaa(
        'ERÄ #$eraNro',
        'Tilanne Se-TÄ ${seTaPisteet.toStringAsFixed(1)} – '
            '${vastustajaPisteet.toStringAsFixed(1)} ${kohde.lyhytNimi} • '
            'Aloittaja: ${vastustajaAloittaa ? kohde.lyhytNimi : 'Se-TÄ'}',
      );

      final simLauta = List.generate(koko, (_) => List.filled(koko, ''));
      _seTaTekoaly.aloitaEra(
        oletusTyyppi: _seTaMuisti.viimeisinVastustajaTyyppi,
      );
      sparrausTekoaly.aloitaEra(kirjaaLokiin: false);

      bool vuoroVastustaja = vastustajaAloittaa;
      int tulos = 0;

      for (int siirtoNro = 1; siirtoNro <= koko * koko; siirtoNro++) {
        final Point<int> p;
        final String merkki;

        if (vuoroVastustaja) {
          if (kohde == OpetusVastustaja.tati) {
            p = sparrausTekoaly.valitseSiirto(
              simLauta,
              aggressiivinenTaTi,
              omaMerkki: 'X',
              tutkimisAste: 0.15,
              kirjaaLokiin: false,
              kaytaVcf: false,
              kaytaAlphaBeta: false,
            );
          } else if (kohde == OpetusVastustaja.mummo) {
            p = sparrausTekoaly.valitseSiirto(
              simLauta,
              puolustavaMummo,
              omaMerkki: 'X',
              tutkimisAste: 0.15,
              kirjaaLokiin: false,
              kaytaVcf: false,
              kaytaAlphaBeta: false,
            );
          } else {
            final (paras, _) = _tekoaly.laskeParasSiirto(
              simLauta,
              _seTaMuisti.nykyinenTaso,
              omaMerkki: 'X',
            );
            p = paras;
          }
          merkki = 'X';
          simLauta[p.x][p.y] = merkki;
          _seTaTekoaly.tarkkaileVastustajanSiirtoa(simLauta, p);
          sparrausTekoaly.tarkkaileVastustajanSiirtoa(simLauta, p);
          PeliLoki.kirjaa(
            'VASTUSTAJA',
            'E$eraNro #$siirtoNro ${kohde.lyhytNimi} -> (${p.x},${p.y})',
          );
        } else {
          p = _seTaTekoaly.valitseSiirto(
            simLauta,
            _seTaMuisti,
            omaMerkki: 'O',
            tutkimisAste: 0.0,
          );
          merkki = 'O';
          simLauta[p.x][p.y] = merkki;
        }

        _seTaTekoaly.kirjaaSiirronNeljanSuorat(
          simLauta,
          p,
          merkki,
          onOma: merkki == 'O',
        );

        if (_tekoaly.etsiVoittorivi(simLauta, p.x, p.y, merkki).isNotEmpty) {
          tulos = (merkki == 'O') ? 1 : -1;
          PeliLoki.kirjaa(
            'LOPPU',
            'Erä #$eraNro voittaja: ${merkki == 'O' ? 'Se-TÄ (O)' : '${kohde.lyhytNimi} (X)'} siirrolla #$siirtoNro',
          );
          break;
        }
        vuoroVastustaja = !vuoroVastustaja;
      }

      if (tulos == 0) {
        final int xNeloset = _etsiNeljanSuoratSim(simLauta, 'X');
        final int oNeloset = _etsiNeljanSuoratSim(simLauta, 'O');
        if (oNeloset > xNeloset) {
          tulos = 1;
        } else if (xNeloset > oNeloset) {
          tulos = -1;
        }
        PeliLoki.kirjaa(
          'LOPPU',
          'Erä #$eraNro lauta täynnä • 4:n suorat Se-TÄ $oNeloset – $xNeloset ${kohde.lyhytNimi}',
        );
      }

      if (tulos > 0) {
        seTaPisteet += 1.0;
      } else if (tulos < 0) {
        vastustajaPisteet += 1.0;
      } else {
        seTaPisteet += 0.5;
        vastustajaPisteet += 0.5;
      }

      _seTaTekoaly.opiErasta(_seTaMuisti, tulos: tulos);
      vastustajaAloittaa = !vastustajaAloittaa;

      if (otteluVoittoTavoite == null ||
          seTaPisteet >= otteluVoittoTavoite ||
          vastustajaPisteet >= otteluVoittoTavoite) {
        PeliLoki.kirjaa(
          'OTTELU LOPPU',
          'Lopputulos: Se-TÄ ${seTaPisteet.toStringAsFixed(1)} – '
              '${vastustajaPisteet.toStringAsFixed(1)} ${kohde.lyhytNimi}',
        );
        break;
      }
    }

    await _tallennaSeTaMuisti();
    final lokiTeksti = PeliLoki.haeTekstina();
    PeliLoki.kaytossa = false;
    return lokiTeksti;
  }

  bool get _onkoEraKesken {
    if (_kierrosLoppu || _otteluLoppu || _onkoSeTaTila) return false;
    return _lauta.any((rivi) => rivi.any((ruutu) => ruutu != ''));
  }

  String _valitse(List<String> lista) =>
      lista[_satunnainen.nextInt(lista.length)];

  void _aloitaOtteluAjalla(int minuutit) {
    _aanet.soitaNappi();
    if (minuutit == 0) {
      _nollaaPelaajanEdistyminen();
      setState(() {
        _kehittajaNappiNakyvissa = false;
        _valittuAikaMin = minuutit;
        _alustaEra(nollaaOttelu: true);
      });
      return;
    }
    setState(() {
      _valittuAikaMin = minuutit;
      _alustaEra(nollaaOttelu: true);
    });
  }

  void _palaaValikkoon() {
    _aanet.soitaNappi();
    _ajastin?.cancel();
    setState(() {
      _valittuAikaMin = null;
    });
  }

  void _kaynnistaEranAjastin() {
    _ajastin?.cancel();
    if (_valittuAikaMin == null || _valittuAikaMin! <= 0) {
      _aikaLoppunut = false;
      return;
    }

    _jaljellaOlevaAika = _valittuAikaMin! * 60;
    _aikaLoppunut = false;

    _ajastin = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _kierrosLoppu || _otteluLoppu) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_jaljellaOlevaAika > 0) {
          _jaljellaOlevaAika--;
          if (_jaljellaOlevaAika <= 10 && _jaljellaOlevaAika > 0) {
            _aanet.soitaVaroitusPiippaus();
          }
        } else {
          timer.cancel();
          _aikaLoppunut = true;
          _tietokoneMiettii = false;
          _ratkaiseNeljanSuorilla('Aika loppui!');
        }
      });
    });
  }

  void _kasitteleAlapainike() {
    if (_otteluLoppu) {
      _aanet.soitaNappi();
      setState(() => _alustaEra(nollaaOttelu: true));
      return;
    }

    if (_onkoEraKesken) {
      _ajastin?.cancel();
      _aanet.soitaTappioTaiAikaLoppu();

      if (_onkoSuurmestari) {
        _seTaTekoaly.opiErasta(_seTaMuisti, tulos: 1);
        _tallennaSeTaMuisti();
      }
      if (_onkoSuurmestari || _onkoTaso2Tai3) {
        _tilastoKeraaja.kirjaaEranTulos(pelaajaVoitti: false);
      }

      final vastustajaNimi = _onkoSuurmestari ? 'Se-TÄ' : 'Äijä';

      setState(() {
        _aijanPisteet += 1.0;
        if (_aijanPisteet >= otteluVoittoRaja) {
          _naytaKehitysAnalyysiJosTappio();
          _kierrosLoppu = true;
          _otteluLoppu = true;
          _tietokoneMiettii = false;
          _tilaTeksti =
              'Luovutit erän – $vastustajaNimi voitti ottelun! (${_muotoilePisteet(_pelaajanPisteet)}–${_muotoilePisteet(_aijanPisteet)})';
          _aijanKommentti = _onkoHarjoittelu
              ? 'Ei haittaa! Aina voi ottaa uuden ottelun, hyvin harjoiteltu!'
              : null;
        } else {
          _alustaEra(nollaaOttelu: false);
          _tilaTeksti =
              'Erä luovutettu (${_muotoilePisteet(_pelaajanPisteet)}–${_muotoilePisteet(_aijanPisteet)}) • $_tilaTeksti';

          if (_onkoHarjoittelu) {
            _aijanKommentti = 'Ei se mitään, uusi erä puhtaalta pöydältä!';
          }
        }
      });
      return;
    }

    _aanet.soitaNappi();
    setState(() => _alustaEra(nollaaOttelu: false));
  }

  void _alustaEra({bool nollaaOttelu = false}) {
    if (nollaaOttelu) {
      _pelaajanPisteet = 0.0;
      _aijanPisteet = 0.0;
      _otteluLoppu = false;
      _pelaajaAloittaa = true;
      _tilastoKeraaja.nollaaOttelu();
    } else if (_valittuAikaMin == 3 || _onkoSeTaTila || _onkoSuurmestari) {
      _pelaajaAloittaa = !_pelaajaAloittaa;
    } else {
      _pelaajaAloittaa = true;
    }

    _tilastoKeraaja.aloitaEra(pelaajaAloittaa: _pelaajaAloittaa);

    _lauta = List.generate(koko, (_) => List.filled(koko, ''));
    _voittorivi = [];
    _uhkaRivi = [];
    _onkoVakavaUhka = false;
    _viimeisinSiirto = null;
    _kierrosLoppu = false;
    _lautaKey.currentState?.nollaaNakyma();
    _kaynnistaEranAjastin();
    if (_onkoSeTaTila) {
      _seTaTekoaly.aloitaEra(
        oletusTyyppi: _seTaMuisti.viimeisinVastustajaTyyppi,
      );

      if (nollaaOttelu) {
        _seTaOdottaaKaynnistysta = true;
        _tietokoneMiettii = false;
        _tilaTeksti = 'Äijä (X) vs. Se-TÄ (O) • Valmiina näytökseen';
        return;
      }

      _arvoNaytosottelunAvaus();
      _seTaOdottaaKaynnistysta = false;
      _tietokoneMiettii = true;
      _tilaTeksti = 'Äijä (X) vs. Se-TÄ (O)';
      Future.delayed(const Duration(milliseconds: 600), () {
        if (!mounted || _kierrosLoppu || _otteluLoppu) return;
        _aijaVsSeTaVuoro(onAijanVuoro: _pelaajaAloittaa);
      });
      return;
    } else if (_onkoSuurmestari) {
      _seTaTekoaly.aloitaEra(
        oletusTyyppi: _seTaMuisti.viimeisinVastustajaTyyppi,
      );
    }

    if (_pelaajaAloittaa) {
      _tietokoneMiettii = false;
      _tilaTeksti = 'Sinun vuorosi (X)';
      _aijanKommentti = _onkoHarjoittelu ? _valitse(_alkuKommentit) : null;
    } else {
      _tietokoneMiettii = true;
      _tilaTeksti = _onkoSuurmestari
          ? 'Se-TÄ aloittaa (O)...'
          : 'Äijä aloittaa (O)...';
      _aijanKommentti = null;
      Future.delayed(const Duration(milliseconds: 650), () {
        if (!mounted || _kierrosLoppu || _otteluLoppu) return;
        _aijanSiirto();
      });
    }
  }

  void _arvoNaytosottelunAvaus() {
    int avausMaara = 0;
    bool vuoroX = _pelaajaAloittaa;
    while (avausMaara < 2) {
      final int r = 5 + _satunnainen.nextInt(5);
      final int s = 5 + _satunnainen.nextInt(5);
      if (_lauta[r][s] == '') {
        _lauta[r][s] = vuoroX ? 'X' : 'O';
        _viimeisinSiirto = Point<int>(r, s);
        if (vuoroX) {
          _seTaTekoaly.tarkkaileVastustajanSiirtoa(_lauta, Point<int>(r, s));
        }
        vuoroX = !vuoroX;
        avausMaara++;
      }
    }
  }

  void _kaynnistaEnsimmainenSeTaEra() {
    _aanet.soitaNappi();
    setState(() {
      _arvoNaytosottelunAvaus();
      _seTaOdottaaKaynnistysta = false;
      _tietokoneMiettii = true;
      _tilaTeksti = 'Äijä (X) vs. Se-TÄ (O)';
    });
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted || _kierrosLoppu || _otteluLoppu) return;
      _aijaVsSeTaVuoro(onAijanVuoro: _pelaajaAloittaa);
    });
  }

  void _aijaVsSeTaVuoro({required bool onAijanVuoro}) {
    if (!mounted || _kierrosLoppu || _otteluLoppu || !_onkoSeTaTila) return;
    final Point<int> siirto;
    final String merkki;
    if (onAijanVuoro) {
      final (paras, _) = _tekoaly.laskeParasSiirto(
        _lauta,
        3, //Mestari-Äijä
        omaMerkki: 'X',
      );
      siirto = paras;
      merkki = 'X';
    } else {
      siirto = _seTaTekoaly.valitseSiirto(
        _lauta,
        _seTaMuisti,
        omaMerkki: 'O',
        tutkimisAste: 0.0,
      );
      merkki = 'O';
    }

    setState(() {
      _lauta[siirto.x][siirto.y] = merkki;
      if (onAijanVuoro) {
        _seTaTekoaly.tarkkaileVastustajanSiirtoa(_lauta, siirto);
      }
      _viimeisinSiirto = siirto;
      if (!_tarkistaVoitto(siirto.x, siirto.y, merkki)) {
        if (onAijanVuoro) {
          _aanet.soitaPelaajaSiirto();
        } else {
          _aanet.soitaAijaSiirto();
        }
        final aijanUhka = _tekoaly.tarkistaAijanUhat(_lauta, merkki: 'X');
        final seTanUhka = _tekoaly.tarkistaAijanUhat(_lauta, merkki: 'O');
        if (seTanUhka.vakava) {
          _uhkaRivi = seTanUhka.ruudut;
          _onkoVakavaUhka = true;
          _tilaTeksti = 'Se-TÄ uhkaa voitolla! • Äijä (X) miettii...';
        } else if (aijanUhka.vakava) {
          _uhkaRivi = aijanUhka.ruudut;
          _onkoVakavaUhka = true;
          _tilaTeksti = 'Äijä uhkaa voitolla! • Se-TÄ (O) miettii...';
        } else if (seTanUhka.ruudut.isNotEmpty) {
          _uhkaRivi = seTanUhka.ruudut;
          _onkoVakavaUhka = false;
          _tilaTeksti = 'Se-TÄ rakentaa riviä • Äijä (X) miettii...';
        } else if (aijanUhka.ruudut.isNotEmpty) {
          _uhkaRivi = aijanUhka.ruudut;
          _onkoVakavaUhka = false;
          _tilaTeksti = 'Äijä rakentaa riviä • Se-TÄ (O) miettii...';
        } else {
          _uhkaRivi = [];
          _onkoVakavaUhka = false;
          _tilaTeksti = onAijanVuoro
              ? 'Se-TÄ (O) miettii...'
              : 'Äijä (X) miettii...';
        }
      }
    });
    if (!_kierrosLoppu && !_otteluLoppu) {
      final int viiveMs;
      if (_onkoVakavaUhka) {
        viiveMs = 2800; // Vakava voittouhka: katsoja ehtii nähdä tilanteen
      } else if (_uhkaRivi.isNotEmpty) {
        viiveMs = 1800; // Uhka rakenteilla: selkeä hidastus
      } else {
        viiveMs = 850; // Normaali pelitahti
      }

      Future.delayed(Duration(milliseconds: viiveMs), () {
        _aijaVsSeTaVuoro(onAijanVuoro: !onAijanVuoro);
      });
    }
  }

  Future<void> _opetaSeTaTaustalla(
    int erienMaara, {
    OpetusVastustaja vastustaja = OpetusVastustaja.kaikki,
    void Function(int tehty, int yhteensa, double tappioPros)? onEdistyminen,
  }) async {
    _aanet.soitaNappi();
    _ajastin?.cancel();

    setState(() {
      _tietokoneMiettii = true;
      _seTaOdottaaKaynnistysta = false;
      _tilaTeksti = 'Opetetaan 0 / $erienMaara erää (${vastustaja.kuvaus})...';
    });

    await Future.delayed(const Duration(milliseconds: 16));
    if (!mounted) return;

    bool aijaAloittaa = true;
    final Set<String> nahdytPelit = <String>{};
    int eranUniikit = 0;

    final SeTaTekoaly sparrausTekoaly = SeTaTekoaly();
    final SeTaMuisti aggressiivinenTaTi = SeTaMuisti(
      nimi: 'Aggressiivinen TÄ-ti',
      painot: {
        'hyokkaysKerroin': 1.25,
        'puolustusKerroin': 0.95,
        'kaksoisuhkaBonus': 1.20,
        'keskustaKerroin': 1.15,
        'hyppyKerroin': 1.15,
      },
    );
    final SeTaMuisti puolustavaMummo = SeTaMuisti(
      nimi: 'Puolustava Mummo',
      painot: {
        'hyokkaysKerroin': 0.90,
        'puolustusKerroin': 1.25,
        'kaksoisuhkaBonus': 1.05,
        'keskustaKerroin': 1.20,
        'hyppyKerroin': 0.95,
      },
    );

    for (int era = 0; era < erienMaara; era++) {
      final simLauta = List.generate(koko, (_) => List.filled(koko, ''));
      _seTaTekoaly.aloitaEra(
        oletusTyyppi: _seTaMuisti.viimeisinVastustajaTyyppi,
      );
      sparrausTekoaly.aloitaEra();

      final int vastustajaTyyppi = switch (vastustaja) {
        OpetusVastustaja.kaikki => era % 3,
        OpetusVastustaja.aija => 0,
        OpetusVastustaja.tati => 1,
        OpetusVastustaja.mummo => 2,
      };
      final bool setaAloittiEran = !aijaAloittaa;

      bool vuoroAija = aijaAloittaa;
      int tulos = 0;
      final int aijanTaso = _seTaMuisti.nykyinenTaso;
      final List<String> siirtoHistoria = [];

      int avausSiirrot = 0;
      while (avausSiirrot < 3) {
        final int r = 4 + _satunnainen.nextInt(7);
        final int s = 4 + _satunnainen.nextInt(7);
        if (simLauta[r][s] == '') {
          final String merkki = vuoroAija ? 'X' : 'O';
          simLauta[r][s] = merkki;
          siirtoHistoria.add('$merkki:$r,$s');
          vuoroAija = !vuoroAija;
          avausSiirrot++;
        }
      }

      int kokonaisSiirrot = 3;

      for (int siirtoNro = 0; siirtoNro < koko * koko - 3; siirtoNro++) {
        final Point<int> p;
        final String merkki;
        if (vuoroAija) {
          if (vastustajaTyyppi == 1) {
            p = sparrausTekoaly.valitseSiirto(
              simLauta,
              aggressiivinenTaTi,
              omaMerkki: 'X',
              tutkimisAste: 0.42,
              onOpetus: true,
              kaytaVcf: false,
            );
          } else if (vastustajaTyyppi == 2) {
            p = sparrausTekoaly.valitseSiirto(
              simLauta,
              puolustavaMummo,
              omaMerkki: 'X',
              tutkimisAste: 0.42,
              onOpetus: true,
              kaytaVcf: false,
            );
          } else {
            final (paras, _) = _tekoaly.laskeParasSiirto(
              simLauta,
              aijanTaso,
              omaMerkki: 'X',
            );
            p = paras;
          }
          merkki = 'X';
        } else {
          p = _seTaTekoaly.valitseSiirto(
            simLauta,
            _seTaMuisti,
            omaMerkki: 'O',
            onOpetus: false,
          );
          merkki = 'O';
        }

        simLauta[p.x][p.y] = merkki;
        _seTaTekoaly.kirjaaSiirronNeljanSuorat(
          simLauta,
          p,
          merkki,
          onOma: merkki == 'O',
        );

        kokonaisSiirrot++;
        if (siirtoHistoria.length < 14) {
          siirtoHistoria.add('$merkki:${p.x},${p.y}');
        }

        if (vuoroAija) {
          _seTaTekoaly.tarkkaileVastustajanSiirtoa(simLauta, p);
          sparrausTekoaly.tarkkaileVastustajanSiirtoa(simLauta, p);
        }

        if (_tekoaly.etsiVoittorivi(simLauta, p.x, p.y, merkki).isNotEmpty) {
          tulos = (merkki == 'O') ? 1 : -1;
          if (tulos == -1) {
            _seTaTekoaly.kirjaaTappioAnalyysi(
              _seTaMuisti,
              setaAloitti: setaAloittiEran,
              siirtojenMaara: kokonaisSiirrot,
              lauta: simLauta,
              voittosiirto: p,
            );
          }
          break;
        }
        vuoroAija = !vuoroAija;
      }
      if (tulos == 0) {
        final int xNeloset = _etsiNeljanSuoratSim(simLauta, 'X');
        final int oNeloset = _etsiNeljanSuoratSim(simLauta, 'O');
        if (oNeloset > xNeloset) {
          tulos = 1;
        } else if (xNeloset > oNeloset) {
          tulos = -1;
        }
      }

      final String sormenjalki = siirtoHistoria.join(';');
      final bool onkoUniikki = nahdytPelit.add(sormenjalki);
      _seTaMuisti.opetusEratYhteensa++;
      if (onkoUniikki) {
        _seTaMuisti.uniikitOpetusErat++;
        eranUniikit++;
      }

      _seTaTekoaly.opiErasta(
        _seTaMuisti,
        tulos: tulos,
        oppimisPaino: onkoUniikki ? 1.0 : 0.25,
      );
      aijaAloittaa = !aijaAloittaa;

      if ((era + 1) % 10 == 0 || era + 1 == erienMaara) {
        if (!mounted) return;
        setState(() {
          _tilaTeksti =
              'Opetetaan ${era + 1} / $erienMaara erää • Tappio (50 erää): ${_seTaMuisti.tappioProsentti.toStringAsFixed(1)} %';
        });
        onEdistyminen?.call(era + 1, erienMaara, _seTaMuisti.tappioProsentti);
        await Future.delayed(const Duration(milliseconds: 16));
      }
    }

    await _tallennaSeTaMuisti();
    if (!mounted) return;
    final double uniikkiProsentti = (eranUniikit / erienMaara) * 100.0;
    setState(() {
      _lauta = List.generate(koko, (_) => List.filled(koko, ''));
      _voittorivi = [];
      _uhkaRivi = [];
      _viimeisinSiirto = null;
      _kierrosLoppu = true;
      _otteluLoppu = false;
      _tietokoneMiettii = false;
      _tilaTeksti =
          'Opetettu $erienMaara erää (uniikit: ${uniikkiProsentti.toStringAsFixed(0)} %) • Tappio (50 erää): ${_seTaMuisti.tappioProsentti.toStringAsFixed(1)} %';
    });
  }

  void _pelaajanSiirto(int rivi, int sarake) {
    if (_lauta[rivi][sarake] != '' ||
        _kierrosLoppu ||
        _otteluLoppu ||
        _tietokoneMiettii) {
      return;
    }
    setState(() {
      _lauta[rivi][sarake] = 'X';
      if (_onkoSuurmestari || _onkoTaso2Tai3) {
        _tilastoKeraaja.kirjaaPelaajanSiirto(_lauta, rivi, sarake);
      }

      if (_onkoSuurmestari) {
        _seTaTekoaly.tarkkaileVastustajanSiirtoa(
          _lauta,
          Point<int>(rivi, sarake),
        );
      }
      _viimeisinSiirto = Point<int>(rivi, sarake);
      _uhkaRivi = [];
      _onkoVakavaUhka = false;
      if (!_tarkistaVoitto(rivi, sarake, 'X')) {
        _aanet.soitaPelaajaSiirto();
      }
    });
    if (!_kierrosLoppu && !_otteluLoppu) {
      setState(() {
        _tietokoneMiettii = true;
        _tilaTeksti = _onkoSuurmestari ? 'Se-TÄ miettii...' : 'Äijä miettii...';
      });
      final viive = _onkoSuurmestari
          ? 450
          : (_onkoHarjoittelu
                ? 1100 + _satunnainen.nextInt(400)
                : (_valittuAikaMin == 5 ? 950 : 650) +
                      _satunnainen.nextInt(350));
      Future.delayed(Duration(milliseconds: viive), () {
        if (!mounted || _kierrosLoppu || _otteluLoppu) return;
        _aijanSiirto();
      });
    }
  }

  void _aijanSiirto() {
    final Point<int> paras;
    bool olikoKovaPuolustus = false;
    if (_onkoSuurmestari) {
      paras = _seTaTekoaly.valitseSiirto(
        _lauta,
        _seTaMuisti,
        omaMerkki: 'O',
        tutkimisAste: 0.0,
      );
    } else {
      final tulos = _tekoaly.laskeParasSiirto(_lauta, _valittuAikaMin);
      paras = tulos.$1;
      olikoKovaPuolustus = tulos.$2;
    }
    setState(() {
      _lauta[paras.x][paras.y] = 'O';
      if (_onkoTaso2Tai3) {
        _tilastoKeraaja.kirjaaVastustajanSiirto(_lauta, paras.x, paras.y);
      }
      _viimeisinSiirto = paras;
      _tietokoneMiettii = false;
      if (!_tarkistaVoitto(paras.x, paras.y, 'O')) {
        _aanet.soitaAijaSiirto();
      }
      if (!_kierrosLoppu && !_otteluLoppu) {
        if (_onkoHarjoittelu) {
          final uhka = _tekoaly.tarkistaAijanUhat(_lauta);
          _uhkaRivi = uhka.ruudut;
          _onkoVakavaUhka = uhka.vakava;
          if (uhka.viesti != null) {
            _aijanKommentti = uhka.viesti;
          } else if (olikoKovaPuolustus && _satunnainen.nextDouble() < 0.65) {
            _aijanKommentti = _valitse(_uhkaaKommentit);
          } else if (_satunnainen.nextDouble() < 0.35) {
            _aijanKommentti = _valitse(_vinkkiKommentit);
          } else {
            _aijanKommentti = null;
          }
        } else {
          _uhkaRivi = [];
          _onkoVakavaUhka = false;
          _aijanKommentti = null;
        }
      }
    });
  }

  String _tarkistaTasonAvausOtteluVoitosta() {
    if (_valittuAikaMin == 5 && _avattuTaso < 2) {
      _tallennaAvattuTaso(2);
      return ' • Uusi taso avattu: Mestari!';
    }
    if (_valittuAikaMin == 3 && _avattuTaso < 3) {
      _tallennaAvattuTaso(3);
      return ' • Uusi taso avattu: Suurmestari (Se-TÄ)!';
    }
    return '';
  }

  void _kasitteleTasapeli(String syyTeksti, {String? harjoitteluKommentti}) {
    _kierrosLoppu = true;
    _tietokoneMiettii = false;
    _onkoVakavaUhka = false;
    _ajastin?.cancel();

    if (_onkoSuurmestari) {
      _seTaTekoaly.opiErasta(_seTaMuisti, tulos: 0);
      _tallennaSeTaMuisti();
    }

    if (_onkoSuurmestari || _onkoTaso2Tai3) {
      _tilastoKeraaja.kirjaaEranTulos(pelaajaVoitti: false);
    }

    _pelaajanPisteet += 0.5;
    _aijanPisteet += 0.5;
    final pisteetTeksti =
        '${_muotoilePisteet(_pelaajanPisteet)}–${_muotoilePisteet(_aijanPisteet)}';

    if (_pelaajanPisteet >= otteluVoittoRaja &&
        _aijanPisteet >= otteluVoittoRaja) {
      _otteluLoppu = true;
      _aanet.soitaNappi();
      _tilaTeksti = '$syyTeksti Ottelu päättyi tasan ($pisteetTeksti)!';
      _aijanKommentti = _onkoHarjoittelu
          ? 'Huikea trilleri, molemmat 3 pisteessä! Otetaanko ratkaiseva uusinta?'
          : null;
    } else if (_pelaajanPisteet >= otteluVoittoRaja) {
      _naytaSuurmestariAnalyysiJosVoitto();
      _otteluLoppu = true;
      if (_onkoSeTaTila) {
        _aanet.soitaNappi();
      } else {
        _aanet.soitaOtteluVoitto();
      }
      final avausViesti = _onkoSeTaTila
          ? ''
          : _tarkistaTasonAvausOtteluVoitosta();
      _tilaTeksti = _onkoSeTaTila
          ? '$syyTeksti +0,5 p – Äijä voitti koko ottelun ($pisteetTeksti)!'
          : '$syyTeksti +0,5 p – Voitit koko ottelun ($pisteetTeksti)!$avausViesti';
      _aijanKommentti = _onkoHarjoittelu
          ? 'Onneksi olkoon mestari! Tasapelipiste riitti koko ottelun voittoon!'
          : null;
    } else if (_aijanPisteet >= otteluVoittoRaja) {
      _otteluLoppu = true;
      _aanet.soitaNappi();
      _naytaKehitysAnalyysiJosTappio();
      final voittaja = (_onkoSeTaTila || _onkoSuurmestari) ? 'Se-TÄ' : 'Äijä';
      _tilaTeksti =
          '$syyTeksti +0,5 p – $voittaja voitti koko ottelun ($pisteetTeksti)!';
      _aijanKommentti = _onkoHarjoittelu
          ? 'Tiukka loppu! Puolikas piste riitti minulle otteluvoittoon. Revanssi?'
          : null;
    } else {
      _aanet.soitaNappi();
      _tilaTeksti = '$syyTeksti Molemmille 0,5 p ($pisteetTeksti).';
      _aijanKommentti = _onkoHarjoittelu ? harjoitteluKommentti : null;
    }
  }

  List<List<Point<int>>> _etsiNeljanSuorat(String merkki) {
    final List<List<Point<int>>> suorat = [];
    final int koko = _lauta.length;
    const suunnat = <Point<int>>[
      Point<int>(0, 1),
      Point<int>(1, 0),
      Point<int>(1, 1),
      Point<int>(1, -1),
    ];
    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        if (_lauta[r][s] != merkki) continue;
        for (final suunta in suunnat) {
          final int dr = suunta.x;
          final int ds = suunta.y;
          final int edellinenR = r - dr;
          final int edellinenS = s - ds;
          if (edellinenR >= 0 &&
              edellinenR < koko &&
              edellinenS >= 0 &&
              edellinenS < koko &&
              _lauta[edellinenR][edellinenS] == merkki) {
            continue;
          }
          final List<Point<int>> rivi = [];
          int nr = r;
          int ns = s;
          while (nr >= 0 &&
              nr < koko &&
              ns >= 0 &&
              ns < koko &&
              _lauta[nr][ns] == merkki) {
            rivi.add(Point<int>(nr, ns));
            nr += dr;
            ns += ds;
          }
          if (rivi.length >= 4) {
            suorat.add(rivi);
          }
        }
      }
    }
    return suorat;
  }

  int _etsiNeljanSuoratSim(List<List<String>> lauta, String merkki) {
    int lukumaara = 0;
    const suunnat = <Point<int>>[
      Point<int>(0, 1),
      Point<int>(1, 0),
      Point<int>(1, 1),
      Point<int>(1, -1),
    ];
    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        if (lauta[r][s] != merkki) continue;
        for (final suunta in suunnat) {
          final int dr = suunta.x;
          final int ds = suunta.y;
          final int edellinenR = r - dr;
          final int edellinenS = s - ds;
          if (edellinenR >= 0 &&
              edellinenR < koko &&
              edellinenS >= 0 &&
              edellinenS < koko &&
              lauta[edellinenR][edellinenS] == merkki) {
            continue;
          }
          int pituus = 0;
          int nr = r;
          int ns = s;
          while (nr >= 0 &&
              nr < koko &&
              ns >= 0 &&
              ns < koko &&
              lauta[nr][ns] == merkki) {
            pituus++;
            nr += dr;
            ns += ds;
          }
          if (pituus >= 4) {
            lukumaara++;
          }
        }
      }
    }
    return lukumaara;
  }

  void _kasitteleEraVoitto(
    String voittajaMerkki, {
    String? customEraTeksti,
    String? customOtteluTeksti,
    String? customHarjoitteluKommentti,
  }) {
    _kierrosLoppu = true;
    _tietokoneMiettii = false;
    _onkoVakavaUhka = false;
    _ajastin?.cancel();

    if (_onkoSuurmestari) {
      _seTaTekoaly.opiErasta(
        _seTaMuisti,
        tulos: voittajaMerkki == 'O' ? 1 : -1,
      );
      _tallennaSeTaMuisti();
    }

    if (_onkoSuurmestari || _onkoTaso2Tai3) {
      _tilastoKeraaja.kirjaaEranTulos(pelaajaVoitti: voittajaMerkki == 'X');
    }

    final vastustajaNimi = _onkoSuurmestari ? 'Se-TÄ' : 'Äijä';
    if (voittajaMerkki == 'X') {
      _pelaajanPisteet += 1.0;
      final pisteet =
          '${_muotoilePisteet(_pelaajanPisteet)}–${_muotoilePisteet(_aijanPisteet)}';
      if (_pelaajanPisteet >= otteluVoittoRaja) {
        _naytaSuurmestariAnalyysiJosVoitto();
        _otteluLoppu = true;
        if (_onkoSeTaTila) {
          _aanet.soitaNappi();
        } else {
          _aanet.soitaOtteluVoitto();
        }
        final avausViesti = _onkoSeTaTila
            ? ''
            : _tarkistaTasonAvausOtteluVoitosta();
        _tilaTeksti =
            customOtteluTeksti ??
            (_onkoSeTaTila
                ? 'Äijä voitti koko ottelun! ($pisteet)'
                : 'Voitit koko ottelun ($pisteet)!$avausViesti');
        _aijanKommentti = _onkoHarjoittelu
            ? (customHarjoitteluKommentti ??
                  'Onneksi olkoon mestari! Voitit koko ottelun tyylillä!')
            : null;
      } else {
        if (_onkoSeTaTila) {
          _aanet.soitaNappi();
        } else {
          _aanet.soitaEraVoitto();
        }
        _tilaTeksti =
            customEraTeksti ??
            (_onkoSeTaTila
                ? 'Äijä vei erän! Tilanne $pisteet'
                : 'Voitit erän! Tilanne $pisteet');
        _aijanKommentti = _onkoHarjoittelu
            ? (customHarjoitteluKommentti ??
                  'Mahtava suoritus! Ansaittu erävoitto sinulle!')
            : null;
      }
    } else {
      _aijanPisteet += 1.0;
      final pisteet =
          '${_muotoilePisteet(_pelaajanPisteet)}–${_muotoilePisteet(_aijanPisteet)}';
      if (_onkoSeTaTila) {
        _aanet.soitaNappi();
      } else {
        _aanet.soitaTappioTaiAikaLoppu();
      }
      if (_aijanPisteet >= otteluVoittoRaja) {
        _otteluLoppu = true;
        _naytaKehitysAnalyysiJosTappio();

        _tilaTeksti =
            customOtteluTeksti ??
            (_onkoSeTaTila
                ? 'Se-TÄ voitti koko ottelun! ($pisteet)'
                : '$vastustajaNimi voitti koko ottelun! ($pisteet)');
        _aijanKommentti = _onkoHarjoittelu
            ? (customHarjoitteluKommentti ??
                  'Kiitos mahtavasta ottelusta! Otetaanko revanssi?')
            : null;
      } else {
        _tilaTeksti =
            customEraTeksti ??
            (_onkoSeTaTila
                ? 'Se-TÄ vei erän! Tilanne $pisteet'
                : '$vastustajaNimi vei erän! Tilanne $pisteet');
        _aijanKommentti = _onkoHarjoittelu
            ? (customHarjoitteluKommentti ??
                  'Sainpas rivin kasaan! Hyvä vastus olit, seuraavassa erässä tasoitat!')
            : null;
      }
    }
  }

  void _ratkaiseNeljanSuorilla(String syyAlku) {
    final xSuorat = _etsiNeljanSuorat('X');
    final oSuorat = _etsiNeljanSuorat('O');
    final int xNeloset = xSuorat.length;
    final int oNeloset = oSuorat.length;
    final List<Point<int>> xRuudut = [for (final suora in xSuorat) ...suora];
    final List<Point<int>> oRuudut = [for (final suora in oSuorat) ...suora];
    final vastustajaNimi = _onkoSuurmestari ? 'Se-TÄ' : 'Äijä';
    if (xNeloset > oNeloset) {
      _voittorivi = xRuudut;
      _uhkaRivi = oRuudut;
      _onkoVakavaUhka = false;
      final pisteet =
          '${_muotoilePisteet(_pelaajanPisteet + 1.0)}–${_muotoilePisteet(_aijanPisteet)}';
      final avausViesti =
          (_pelaajanPisteet + 1.0 >= otteluVoittoRaja && !_onkoSeTaTila)
          ? _tarkistaTasonAvausOtteluVoitosta()
          : '';
      _kasitteleEraVoitto(
        'X',
        customEraTeksti: _onkoSeTaTila
            ? '$syyAlku Äijä vei erän 4:n suorilla ($xNeloset–$oNeloset)! Tilanne $pisteet'
            : '$syyAlku Voitit erän 4:n suorilla ($xNeloset–$oNeloset)! Tilanne $pisteet',
        customOtteluTeksti: _onkoSeTaTila
            ? '$syyAlku Äijä voitti koko ottelun 4:n suorilla ($xNeloset–$oNeloset)!'
            : '$syyAlku Voitit koko ottelun 4:n suorilla ($xNeloset–$oNeloset)!$avausViesti',
        customHarjoitteluKommentti:
            '$syyAlku Veit erän 4:n suorilla $xNeloset–$oNeloset! Hienosti pelattu!',
      );
    } else if (oNeloset > xNeloset) {
      _voittorivi = oRuudut;
      _uhkaRivi = xRuudut;
      _onkoVakavaUhka = false;
      final pisteet =
          '${_muotoilePisteet(_pelaajanPisteet)}–${_muotoilePisteet(_aijanPisteet + 1.0)}';
      _kasitteleEraVoitto(
        'O',
        customEraTeksti: _onkoSeTaTila
            ? '$syyAlku Se-TÄ vei erän 4:n suorilla ($oNeloset–$xNeloset)! Tilanne $pisteet'
            : '$syyAlku $vastustajaNimi vei erän 4:n suorilla ($oNeloset–$xNeloset)! Tilanne $pisteet',
        customOtteluTeksti: _onkoSeTaTila
            ? '$syyAlku Se-TÄ voitti koko ottelun 4:n suorilla ($oNeloset–$xNeloset)!'
            : '$syyAlku $vastustajaNimi voitti koko ottelun 4:n suorilla ($oNeloset–$xNeloset)!',
        customHarjoitteluKommentti:
            '$syyAlku Minulla oli enemmän 4:n suoria ($oNeloset–$xNeloset)! Revanssi?',
      );
    } else {
      _voittorivi = [...xRuudut, ...oRuudut];
      _uhkaRivi = [];
      _onkoVakavaUhka = false;
      _aanet.soitaNappi();
      _kasitteleTasapeli(
        '$syyAlku 4:n suorat tasan ($xNeloset–$oNeloset).',
        harjoitteluKommentti:
            '$syyAlku 4:n suorat tasan $xNeloset–$oNeloset – jaetaan pisteet!',
      );
    }
  }

  bool _tarkistaVoitto(int rivi, int sarake, String merkki) {
    final voittorivi = _tekoaly.etsiVoittorivi(_lauta, rivi, sarake, merkki);
    if (voittorivi.isNotEmpty) {
      _uhkaRivi = [];
      _voittorivi = voittorivi;
      _onkoVakavaUhka = false;
      _kasitteleEraVoitto(merkki);
      return true;
    }
    if (!_lauta.any((r) => r.contains(''))) {
      _ratkaiseNeljanSuorilla('Lauta täynnä!');
      return true;
    }
    if (!_onkoSeTaTila) {
      _tilaTeksti = 'Sinun vuorosi (X)';
    }
    return false;
  }

  String _muotoileAika(int sek) =>
      '${(sek ~/ 60).toString().padLeft(2, '0')}:${(sek % 60).toString().padLeft(2, '0')}';
  String _muotoilePisteet(double p) {
    if ((p - p.round()).abs() < 0.01) {
      return p.round().toString();
    }
    return p.toStringAsFixed(1).replaceAll('.', ',');
  }

  String _vaikeustasoTeksti() {
    if (_onkoSeTaTila) return 'Äijä vs. Se-TÄ';
    if (_onkoSuurmestari) return 'Suurmestari (Se-TÄ)';
    if (_onkoHarjoittelu) return 'Harjoittelu (ei aikarajaa)';
    if (_valittuAikaMin == 5) return 'Haastaja (5 min)';
    return 'Mestari (3 min)';
  }

  Widget _muteNappi() {
    final IconData ikoni;
    final String vihje;
    final Color vari;

    if (_aanet.mykistetty) {
      ikoni = Icons.volume_off;
      vihje = 'Äänet: Mykistetty (klikata -> Retro)';
      vari = Colors.grey;
    } else if (_aanet.onkoNhlTeema) {
      ikoni = Icons.sports_hockey;
      vihje = 'Äänet: NHL Urut (klikata -> Mykistä)';
      vari = Colors.deepOrange;
    } else {
      ikoni = Icons.volume_up;
      vihje = 'Äänet: Retro (klikata -> NHL Urut)';
      vari = Colors.indigo;
    }

    return IconButton(
      icon: Icon(ikoni, color: vari),
      tooltip: vihje,
      onPressed: () {
        setState(() {
          if (_aanet.mykistetty) {
            _aanet.mykistetty = false;
            _aanet.onkoNhlTeema = false;
            _aanet.soitaNappi();
          } else if (!_aanet.onkoNhlTeema) {
            _aanet.onkoNhlTeema = true;
            _aanet.soitaEraVoitto();
          } else {
            _aanet.mykistetty = true;
          }
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_valittuAikaMin == null) {
      final bool mestariAuki = _avattuTaso >= 2;
      final bool suurmestariAuki = _avattuTaso >= 3;
      return Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          actions: [_muteNappi()],
        ),
        body: ValikkoTausta(
          child: SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24.0, 8.0, 24.0, 20.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.22,
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            'assets/icon.png',
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 14),
                        GestureDetector(
                          onTap: _kasitteleSalainenOtsikkoNapautus,
                          child: const Text(
                            'ÄijäShakki 3.1',
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              color: Colors.indigo,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Viisi suoraan tai vinoon • Voita 3 erällä koko ottelu\nValitse pelitila:',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5,
                            color: Colors.black54,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _valintaNappi(
                          min: 0,
                          merkki: '1',
                          otsikko: 'Harjoittelu',
                          kuvaus: 'Ei aikarajaa, opettavainen ja reilu vastus',
                          vari: Colors.teal,
                          lukittu: false,
                        ),
                        const SizedBox(height: 10),
                        _valintaNappi(
                          min: 5,
                          merkki: '2',
                          otsikko: 'Haastaja • 5 min erät',
                          kuvaus: 'Keskivaikea haaste ja sopiva pelitahti',
                          vari: Colors.indigo,
                          lukittu: false,
                        ),
                        const SizedBox(height: 10),
                        _valintaNappi(
                          min: 3,
                          merkki: '3',
                          otsikko: 'Mestari • 3 min erät',
                          kuvaus: mestariAuki
                              ? 'Kova haaste kokeneelle pelaajalle!'
                              : 'Lukittu – voita ottelu Haastaja-tasolla',
                          vari: Colors.deepOrange,
                          lukittu: !mestariAuki,
                        ),
                        const SizedBox(height: 10),
                        _valintaNappi(
                          min: -2,
                          merkki: '4',
                          otsikko: 'Suurmestari • Se-TÄ',
                          kuvaus: suurmestariAuki
                              ? 'Haasta huippuunsa oppinut Se-TÄ (ei aikarajaa)'
                              : 'Lukittu – voita ottelu Mestari-tasolla',
                          vari: Colors.deepPurple,
                          lukittu: !suurmestariAuki,
                        ),
                        const SizedBox(height: 10),
                        _valintaNappi(
                          min: -1,
                          merkki: '5',
                          otsikko: 'Näytösottelu • Äijä vs. Se-TÄ',
                          kuvaus: suurmestariAuki
                              ? 'Katso kun Mestari-Äijä ja Se-TÄ ottavat mittaa'
                              : 'Lukittu – avautuu Suurmestari-tason myötä',
                          vari: Colors.purple,
                          lukittu: !suurmestariAuki,
                        ),

                        if (_kehittajaNappiNakyvissa) ...[
                          const SizedBox(height: 10),
                          _valintaNappi(
                            min: -99,
                            merkki: '6',
                            otsikko: 'Kehittäjä & Opetustila',
                            kuvaus:
                                'Se-TÄ:n opetus, kertoimet ja testaustyökalut',
                            vari: Colors.blueGrey,
                            lukittu: false,
                            onTapOverride: () {
                              _aanet.soitaNappi();
                              _avaaKehittajaValikko();
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final onKiire =
        !_onkoHarjoittelu &&
        !_onkoSeTaTila &&
        !_onkoSuurmestari &&
        _jaljellaOlevaAika <= 30 &&
        !_kierrosLoppu &&
        !_otteluLoppu;
    final onUhka = (_onkoHarjoittelu || _onkoSeTaTila) && _uhkaRivi.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'ÄijäShakki • ${_vaikeustasoTeksti()}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Vaihda vaikeustasoa',
          onPressed: _palaaValikkoon,
        ),
        actions: [_muteNappi()],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: double.infinity),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10.0, 6.0, 10.0, 12.0),
              child: Column(
                children: [
                  if (_onkoSeTaTila)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _pisteKortti(
                          'Äijä (X)',
                          _pelaajanPisteet,
                          Colors.pink.shade600,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Column(
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.visibility_outlined,
                                    size: 15,
                                    color: Colors.purple,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Näytösottelu',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.purple,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 1),
                              Text(
                                'Äijä vs. Se-TÄ',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _pisteKortti('Se-TÄ (O)', _aijanPisteet, Colors.purple),
                      ],
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _pisteKortti(
                          'Sinä (X)',
                          _pelaajanPisteet,
                          Colors.indigo,
                        ),
                        _ajastinKortti(onKiire),
                        _pisteKortti(
                          _onkoSuurmestari ? 'Se-TÄ (O)' : 'Äijä (O)',
                          _aijanPisteet,
                          _onkoSuurmestari
                              ? Colors.purple
                              : Colors.pink.shade600,
                        ),
                      ],
                    ),

                  const SizedBox(height: 8),
                  if (_onkoHarjoittelu && _aijanKommentti != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: onUhka
                            ? (_onkoVakavaUhka
                                  ? Colors.red.shade50
                                  : Colors.orange.shade50)
                            : Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: onUhka
                              ? (_onkoVakavaUhka
                                    ? Colors.red.shade400
                                    : Colors.orange.shade400)
                              : Colors.amber.shade300,
                          width: onUhka ? 1.6 : 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: onUhka
                                ? (_onkoVakavaUhka
                                      ? Colors.red.shade700
                                      : Colors.orange.shade800)
                                : Colors.pink.shade600,
                            child: onUhka
                                ? const Icon(
                                    Icons.warning_amber_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  )
                                : const Text(
                                    'Ä',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _aijanKommentti!,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: onUhka
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: Colors.black87,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    _tilaTeksti,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _aikaLoppunut
                          ? Colors.red.shade700
                          : (_otteluLoppu
                                ? Colors.green.shade800
                                : (_kierrosLoppu
                                      ? Colors.indigo
                                      : Colors.black87)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Center(
                      child: PelilautaWidget(
                        automaattiZoomPaalla: _automaattiZoomPaalla,
                        koordinaatitPaalla: _koordinaatitPaalla,
                        onVaihdaAutomaattiZoom: () {
                          setState(
                            () =>
                                _automaattiZoomPaalla = !_automaattiZoomPaalla,
                          );
                        },
                        onVaihdaKoordinaatit: () {
                          setState(
                            () => _koordinaatitPaalla = !_koordinaatitPaalla,
                          );
                        },
                        key: _lautaKey,

                        lauta: _lauta,
                        voittorivi: _voittorivi,
                        uhkaRivi: _uhkaRivi,
                        onkoVakavaUhka: _onkoVakavaUhka,
                        viimeisinSiirto: _viimeisinSiirto,
                        estetty:
                            _kierrosLoppu || _otteluLoppu || _tietokoneMiettii,
                        onValitseRuutu: _pelaajanSiirto,
                        onZoomNappiPainettu: _aanet.soitaNappi,
                        onZoomMuuttui: () => setState(() {}),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_lautaKey.currentState != null)
                        _lautaKey.currentState!.zoomOhjaimet(),
                      const SizedBox(width: 10),
                      if (_onkoSeTaTila) ...[
                        FilledButton.icon(
                          onPressed: _tietokoneMiettii
                              ? null
                              : (_seTaOdottaaKaynnistysta
                                    ? _kaynnistaEnsimmainenSeTaEra
                                    : _kasitteleAlapainike),
                          icon: Icon(
                            _seTaOdottaaKaynnistysta
                                ? Icons.play_arrow
                                : (_otteluLoppu
                                      ? Icons.emoji_events
                                      : Icons.refresh),
                          ),
                          label: Text(
                            _seTaOdottaaKaynnistysta
                                ? 'Käynnistä 1. erä'
                                : (_otteluLoppu
                                      ? 'Uusi näytösottelu'
                                      : 'Seuraava erä'),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                (_seTaOdottaaKaynnistysta || _otteluLoppu)
                                ? Colors.green.shade700
                                : Colors.indigo,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            textStyle: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ] else ...[
                        Flexible(
                          child: FilledButton.icon(
                            onPressed: _kasitteleAlapainike,
                            icon: Icon(
                              _otteluLoppu
                                  ? Icons.emoji_events
                                  : (_onkoEraKesken
                                        ? Icons.flag
                                        : Icons.refresh),
                            ),
                            label: Text(
                              _otteluLoppu
                                  ? 'Uusi ottelu'
                                  : (_onkoEraKesken
                                        ? 'Luovuta erä'
                                        : ((_onkoHarjoittelu ||
                                                  _onkoSuurmestari)
                                              ? 'Seuraava erä'
                                              : 'Seuraava erä ($_valittuAikaMin min)')),
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: _otteluLoppu
                                  ? Colors.green.shade700
                                  : (_onkoEraKesken
                                        ? Colors.orange.shade800
                                        : (_aikaLoppunut
                                              ? Colors.red.shade700
                                              : null)),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 11,
                              ),
                              textStyle: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _valintaNappi({
    required int min,
    required String merkki,
    required String otsikko,
    required String kuvaus,
    required Color vari,
    required bool lukittu,
    VoidCallback? onTapOverride,
  }) {
    final Color nayttoVari = lukittu ? Colors.grey : vari;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: lukittu
            ? null
            : () => onTapOverride != null
                  ? onTapOverride()
                  : _aloitaOtteluAjalla(min),
        style: ElevatedButton.styleFrom(
          backgroundColor: lukittu ? Colors.grey.shade100 : Colors.white,
          foregroundColor: nayttoVari,
          disabledBackgroundColor: Colors.grey.shade100,
          disabledForegroundColor: Colors.grey,
          elevation: lukittu ? 0 : 2,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: nayttoVari.withValues(alpha: lukittu ? 0.25 : 0.35),
              width: 1.5,
            ),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: nayttoVari.withValues(alpha: 0.12),
              foregroundColor: nayttoVari,
              child: lukittu
                  ? const Icon(Icons.lock_outline, size: 18)
                  : Text(
                      merkki,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    otsikko,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    kuvaus,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            Icon(lukittu ? Icons.lock : Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _ajastinKortti(bool onKiire) {
    if (_onkoSeTaTila || _onkoSuurmestari) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.trending_up, size: 14, color: Colors.purple),
                const SizedBox(width: 4),
                Text(
                  _onkoSuurmestari ? 'Suurmestari' : _seTaMuisti.tasoNimi,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.purple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 1),
            Text(
              _onkoSuurmestari
                  ? 'Ei aikarajaa'
                  : 'Tappio: ${_seTaMuisti.tappioProsentti.toStringAsFixed(0)} %',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            Text(
              'H:${_seTaMuisti.painot['hyokkaysKerroin']!.toStringAsFixed(2)} • P:${_seTaMuisti.painot['puolustusKerroin']!.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 10.5, color: Colors.black54),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: onKiire ? Colors.red.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: onKiire
            ? Border.all(color: Colors.red.shade400, width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _onkoHarjoittelu ? Icons.all_inclusive : Icons.timer_outlined,
                size: 15,
                color: onKiire ? Colors.red.shade700 : Colors.black54,
              ),
              const SizedBox(width: 4),
              Text(
                _onkoHarjoittelu ? 'Harjoittelu' : 'Eräaika',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: onKiire ? Colors.red.shade700 : Colors.black54,
                ),
              ),
            ],
          ),
          const SizedBox(height: 1),
          Text(
            _onkoHarjoittelu ? 'Ei rajaa' : _muotoileAika(_jaljellaOlevaAika),
            style: TextStyle(
              fontSize: _onkoHarjoittelu ? 16 : 19,
              fontWeight: FontWeight.bold,
              color: onKiire ? Colors.red.shade700 : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pisteKortti(String otsikko, double pisteet, Color vari) {
    return Container(
      width: 112,
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            otsikko,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: vari,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            '${_muotoilePisteet(pisteet)} / 3',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
