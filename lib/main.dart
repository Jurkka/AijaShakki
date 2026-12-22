import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'aija_tekoaly.dart';
import 'pelilauta_widget.dart';
import 'retro_aanet.dart';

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
  bool _automaattiZoomPaalla = true;

  int? _valittuAikaMin;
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

  @override
  void dispose() {
    _ajastin?.cancel();
    _aanet.dispose();
    super.dispose();
  }

  bool get _onkoHarjoittelu => _valittuAikaMin == 0;

  bool get _onkoEraKesken {
    if (_kierrosLoppu || _otteluLoppu) return false;
    return _lauta.any((rivi) => rivi.any((ruutu) => ruutu == 'X'));
  }

  String _valitse(List<String> lista) =>
      lista[_satunnainen.nextInt(lista.length)];

  void _vaihdaMykistys() {
    setState(() => _aanet.mykistetty = !_aanet.mykistetty);
    if (!_aanet.mykistetty) _aanet.soitaNappi();
  }

  void _aloitaOtteluAjalla(int minuutit) {
    _aanet.soitaNappi();
    setState(() {
      _valittuAikaMin = minuutit;
      _alustaEra(nollaaOttelu: true);
    });
  }

  void _palaaValikkoon() {
    _aanet.soitaNappi();
    _ajastin?.cancel();
    setState(() => _valittuAikaMin = null);
  }

  void _kaynnistaEranAjastin() {
    _ajastin?.cancel();
    if (_valittuAikaMin == null || _valittuAikaMin == 0) {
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

      setState(() {
        _aijanPisteet += 1.0;
        if (_aijanPisteet >= otteluVoittoRaja) {
          _kierrosLoppu = true;
          _otteluLoppu = true;
          _tietokoneMiettii = false;
          _tilaTeksti =
              'Luovutit erän – Äijä voitti ottelun! (${_muotoilePisteet(_pelaajanPisteet)}–${_muotoilePisteet(_aijanPisteet)})';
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
    } else if (_valittuAikaMin == 3) {
      _pelaajaAloittaa = !_pelaajaAloittaa;
    } else {
      _pelaajaAloittaa = true;
    }

    _lauta = List.generate(koko, (_) => List.filled(koko, ''));
    _voittorivi = [];
    _uhkaRivi = [];
    _onkoVakavaUhka = false;
    _viimeisinSiirto = null;
    _kierrosLoppu = false;
    _lautaKey.currentState?.nollaaNakyma();
    _kaynnistaEranAjastin();

    if (_pelaajaAloittaa) {
      _tietokoneMiettii = false;
      _tilaTeksti = 'Sinun vuorosi (X)';
      _aijanKommentti = _onkoHarjoittelu ? _valitse(_alkuKommentit) : null;
    } else {
      _tietokoneMiettii = true;
      _tilaTeksti = 'Äijä aloittaa (O)...';
      _aijanKommentti = null;
      Future.delayed(const Duration(milliseconds: 650), () {
        if (!mounted || _kierrosLoppu || _otteluLoppu) return;
        _aijanSiirto();
      });
    }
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
      _viimeisinSiirto = Point(rivi, sarake);
      _uhkaRivi = [];
      _onkoVakavaUhka = false;
      if (!_tarkistaVoitto(rivi, sarake, 'X')) {
        _aanet.soitaPelaajaSiirto();
      }
    });

    if (!_kierrosLoppu && !_otteluLoppu) {
      setState(() {
        _tietokoneMiettii = true;
        _tilaTeksti = 'Äijä miettii...';
      });

      final viive = _onkoHarjoittelu
          ? 1100 + _satunnainen.nextInt(400)
          : (_valittuAikaMin == 5 ? 950 : 650) + _satunnainen.nextInt(350);

      Future.delayed(Duration(milliseconds: viive), () {
        if (!mounted || _kierrosLoppu || _otteluLoppu) return;
        _aijanSiirto();
      });
    }
  }

  void _aijanSiirto() {
    final (paras, olikoKovaPuolustus) =
        _tekoaly.laskeParasSiirto(_lauta, _valittuAikaMin);

    setState(() {
      _lauta[paras.x][paras.y] = 'O';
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

  void _kasitteleTasapeli(String syyTeksti, {String? harjoitteluKommentti}) {
    _kierrosLoppu = true;
    _onkoVakavaUhka = false;
    _ajastin?.cancel();

    _pelaajanPisteet += 0.5;
    _aijanPisteet += 0.5;

    final pisteetTeksti =
        '${_muotoilePisteet(_pelaajanPisteet)}–${_muotoilePisteet(_aijanPisteet)}';

    if (_pelaajanPisteet >= otteluVoittoRaja &&
        _aijanPisteet >= otteluVoittoRaja) {
      _otteluLoppu = true;
      _tilaTeksti = '$syyTeksti Ottelu päättyi tasan ($pisteetTeksti)!';
      _aijanKommentti = _onkoHarjoittelu
          ? 'Huikea trilleri, molemmat 3 pisteessä! Otetaanko ratkaiseva uusinta?'
          : null;
    } else if (_pelaajanPisteet >= otteluVoittoRaja) {
      _otteluLoppu = true;
      _aanet.soitaOtteluVoitto();
      _tilaTeksti =
          '$syyTeksti +0,5 p – Voitit koko ottelun ($pisteetTeksti)!';
      _aijanKommentti = _onkoHarjoittelu
          ? 'Onneksi olkoon mestari! Tasapelipiste riitti koko ottelun voittoon!'
          : null;
    } else if (_aijanPisteet >= otteluVoittoRaja) {
      _otteluLoppu = true;
      _tilaTeksti =
          '$syyTeksti +0,5 p – Äijä voitti koko ottelun ($pisteetTeksti)!';
      _aijanKommentti = _onkoHarjoittelu
          ? 'Tiukka loppu! Puolikas piste riitti minulle otteluvoittoon. Revanssi?'
: null;
} else {
_tilaTeksti = '$syyTeksti Molemmille 0,5 p ($pisteetTeksti).';
_aijanKommentti = _onkoHarjoittelu ? harjoitteluKommentti : null;
}
}
  List<List<Point<int>>> _etsiNeljanSuorat(String merkki) {
    final List<List<Point<int>>> suorat = [];
    final int koko = _lauta.length;
    const suunnat = <Point<int>>[
      Point(0, 1),  // vaaka
      Point(1, 0),  // pysty
      Point(1, 1),  // vino alas-oikealle
      Point(1, -1), // vino alas-vasemmalle
    ];

    for (int r = 0; r < koko; r++) {
      for (int s = 0; s < koko; s++) {
        if (_lauta[r][s] != merkki) continue;

        for (final suunta in suunnat) {
          final int dr = suunta.x.toInt();
          final int ds = suunta.y.toInt();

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
            rivi.add(Point(nr, ns));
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

void _kasitteleEraVoitto(
String voittajaMerkki, {
String? customEraTeksti,
String? customOtteluTeksti,
String? customHarjoitteluKommentti,
}) {
_kierrosLoppu = true;
_onkoVakavaUhka = false;
_ajastin?.cancel();
if (voittajaMerkki == 'X') {
_pelaajanPisteet += 1.0;
final pisteet =
'${_muotoilePisteet(_pelaajanPisteet)}–${_muotoilePisteet(_aijanPisteet)}';
if (_pelaajanPisteet >= otteluVoittoRaja) {
_otteluLoppu = true;
_aanet.soitaOtteluVoitto();
_tilaTeksti =
customOtteluTeksti ?? 'Voitit koko ottelun Äijää vastaan!';
_aijanKommentti = _onkoHarjoittelu
? (customHarjoitteluKommentti ??
'Onneksi olkoon mestari! Voitit koko ottelun tyylillä!')
: null;
} else {
_aanet.soitaEraVoitto();
_tilaTeksti = customEraTeksti ?? 'Voitit erän! Tilanne $pisteet';
_aijanKommentti = _onkoHarjoittelu
? (customHarjoitteluKommentti ??
'Mahtava suoritus! Ansaittu erävoitto sinulle!')
: null;
}
} else {
_aijanPisteet += 1.0;
final pisteet =
'${_muotoilePisteet(_pelaajanPisteet)}–${_muotoilePisteet(_aijanPisteet)}';
_aanet.soitaTappioTaiAikaLoppu();
if (_aijanPisteet >= otteluVoittoRaja) {
_otteluLoppu = true;
_tilaTeksti =
customOtteluTeksti ?? 'Äijä voitti koko ottelun! ($pisteet)';
_aijanKommentti = _onkoHarjoittelu
? (customHarjoitteluKommentti ??
'Kiitos mahtavasta ottelusta! Otetaanko revanssi?')
: null;
} else {
_tilaTeksti = customEraTeksti ?? 'Äijä vei erän! Tilanne $pisteet';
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

    final xRuudut = [for (final suora in xSuorat) ...suora];
    final oRuudut = [for (final suora in oSuorat) ...suora];

    if (xNeloset > oNeloset) {
      _voittorivi = xRuudut;
      _uhkaRivi = oRuudut;
      _onkoVakavaUhka = false;

      final pisteet =
          '${_muotoilePisteet(_pelaajanPisteet + 1.0)}–${_muotoilePisteet(_aijanPisteet)}';
      _kasitteleEraVoitto(
        'X',
        customEraTeksti:
            '$syyAlku Voitit erän 4:n suorilla ($xNeloset–$oNeloset)! Tilanne $pisteet',
        customOtteluTeksti:
            '$syyAlku Voitit koko ottelun 4:n suorilla ($xNeloset–$oNeloset)!',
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
        customEraTeksti:
            '$syyAlku Äijä vei erän 4:n suorilla ($oNeloset–$xNeloset)! Tilanne $pisteet',
        customOtteluTeksti:
            '$syyAlku Äijä voitti koko ottelun 4:n suorilla ($oNeloset–$xNeloset)!',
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

_tilaTeksti = 'Sinun vuorosi (X)';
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
if (_onkoHarjoittelu) return 'Alle 10 v. (ei aikarajaa)';
if (_valittuAikaMin == 5) return '10–60 v. (5 min)';
return 'Yli 60 v. (3 min)';
}
Widget _muteNappi() => IconButton(
icon: Icon(
_aanet.mykistetty ? Icons.volume_off : Icons.volume_up,
color: _aanet.mykistetty ? Colors.grey : Colors.indigo,
),
tooltip: _aanet.mykistetty ? 'Äänet päälle' : 'Mykistä äänet',
onPressed: _vaihdaMykistys,
);
  @override
  Widget build(BuildContext context) {
    if (_valittuAikaMin == null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          actions: [_muteNappi()],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        'assets/icon.png',
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                      ),
                    ),

                    const SizedBox(height: 16),
                    const Text(
                      'ÄijäShakki',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Colors.indigo,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Viisi suoraan tai vinoon • Voita 3 erällä koko ottelu\nValitse ikäryhmääsi sopiva pelimuoto:',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 15, color: Colors.black54, height: 1.4),
                    ),
                    const SizedBox(height: 28),
                    _valintaNappi(0, '∞', 'Alle 10-vuotiaille • Harjoittelu',
                        'Ei aikarajaa, opettavainen ja reilu vastus', Colors.teal),
                    const SizedBox(height: 12),
                    _valintaNappi(5, '5', '10–60-vuotiaille • 5 min erät',
                        'Keskivaikea haaste ja sopiva pelitahti', Colors.indigo),
                    const SizedBox(height: 12),
                    _valintaNappi(3, '3', 'Yli 60-vuotiaille • 3 min erät',
                        'Tosi vaikea mestaruustaso kokeneille!', Colors.deepOrange),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final onKiire = !_onkoHarjoittelu &&
        _jaljellaOlevaAika <= 30 &&
        !_kierrosLoppu &&
        !_otteluLoppu;
    final onUhka = _onkoHarjoittelu && _uhkaRivi.isNotEmpty;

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
          tooltip: 'Vaihda pelimuotoa',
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _pisteKortti('Sinä (X)', _pelaajanPisteet, Colors.indigo),
                      _ajastinKortti(onKiire),
                      _pisteKortti(
                          'Äijä (O)', _aijanPisteet, Colors.pink.shade600),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_onkoHarjoittelu && _aijanKommentti != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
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
                                ? const Icon(Icons.warning_amber_rounded,
                                    color: Colors.white, size: 18)
                                : const Text('Ä',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _aijanKommentti!,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight:
                                    onUhka ? FontWeight.w600 : FontWeight.normal,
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
                              : (_kierrosLoppu ? Colors.indigo : Colors.black87)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Center(
                      child: PelilautaWidget(
                        automaattiZoomPaalla: _automaattiZoomPaalla,
onVaihdaAutomaattiZoom: () {
  setState(() => _automaattiZoomPaalla = !_automaattiZoomPaalla);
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
                      Flexible(
                        child: FilledButton.icon(
                          onPressed: _kasitteleAlapainike,
                          icon: Icon(_otteluLoppu
                              ? Icons.emoji_events
                              : (_onkoEraKesken ? Icons.flag : Icons.refresh)),
                          label: Text(
                            _otteluLoppu
                                ? 'Uusi ottelu'
                                : (_onkoEraKesken
                                    ? 'Luovuta erä'
                                    : (_onkoHarjoittelu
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
                                horizontal: 20, vertical: 11),
                            textStyle: const TextStyle(
                                fontSize: 14.5, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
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


  Widget _valintaNappi(int min, String merkki, String otsikko, String kuvaus, Color vari) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () => _aloitaOtteluAjalla(min),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: vari,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: vari.withValues(alpha: 0.3), width: 1.5),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: vari.withValues(alpha: 0.12),
              foregroundColor: vari,
              child: Text(merkki, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(otsikko, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold)),
                  Text(kuvaus, style: const TextStyle(fontSize: 13, color: Colors.black54)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _ajastinKortti(bool onKiire) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: onKiire ? Colors.red.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: onKiire ? Border.all(color: Colors.red.shade400, width: 1.5) : null,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_onkoHarjoittelu ? Icons.all_inclusive : Icons.timer_outlined,
                  size: 15, color: onKiire ? Colors.red.shade700 : Colors.black54),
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
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Text(otsikko, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: vari)),
          const SizedBox(height: 1),
          Text('${_muotoilePisteet(pisteet)} / 3',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
