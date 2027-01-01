import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class OtteluTilastoKeraaja {
  int pelaajanSiirrotYhteensa = 0;
  int keskustaSiirrot = 0;
  int kaksoisUhat = 0;
  int hyppyUhat = 0;
  int suoratNeloset = 0;

  int pelatutErat = 0;
  int voitetutErat = 0;
  int voitotAloittajana = 0;
  int voitotKakkosena = 0;
  final List<int> voittoErienSiirtomaarat = [];

  int vastustajanKaksoisUhat = 0;
  int vastustajanHyppyUhat = 0;
  int torjumattomatUhat = 0;
  final List<int> tappioErienSiirtomaarat = [];

  int _nykyisenEranSiirrot = 0;
  bool _aloittikoPelaajaEran = true;

  static const int koko = 15;
  static const List<Point<int>> suunnat = [
    Point<int>(0, 1),
    Point<int>(1, 0),
    Point<int>(1, 1),
    Point<int>(1, -1),
  ];

  void nollaaOttelu() {
    pelaajanSiirrotYhteensa = 0;
    keskustaSiirrot = 0;
    kaksoisUhat = 0;
    hyppyUhat = 0;
    suoratNeloset = 0;
    pelatutErat = 0;
    voitetutErat = 0;
    voitotAloittajana = 0;
    voitotKakkosena = 0;
    voittoErienSiirtomaarat.clear();

    vastustajanKaksoisUhat = 0;
    vastustajanHyppyUhat = 0;
    torjumattomatUhat = 0;
    tappioErienSiirtomaarat.clear();

    _nykyisenEranSiirrot = 0;
  }

  void aloitaEra({required bool pelaajaAloittaa}) {
    _nykyisenEranSiirrot = 0;
    _aloittikoPelaajaEran = pelaajaAloittaa;
  }

  void kirjaaPelaajanSiirto(List<List<String>> lauta, int rivi, int sarake) {
    pelaajanSiirrotYhteensa++;
    _nykyisenEranSiirrot++;

    final etaisyys = (rivi - koko ~/ 2).abs() + (sarake - koko ~/ 2).abs();
    if (etaisyys <= 4) {
      keskustaSiirrot++;
    }

    int uhatTassaSiirrossa = 0;
    bool loysiHyppyUhan = false;
    bool loysiNelosen = false;

    for (final suunta in suunnat) {
      final int dr = suunta.x;
      final int ds = suunta.y;

      int maara = 1;
      int avoimet = 0;

      int r = rivi + dr;
      int s = sarake + ds;
      while (_onLaudalla(r, s) && lauta[r][s] == 'X') {
        maara++;
        r += dr;
        s += ds;
      }
      final bool etuAuki = _onLaudalla(r, s) && lauta[r][s] == '';
      if (etuAuki) avoimet++;

      int etuHyppy = 0;
      if (etuAuki) {
        int hr = r + dr;
        int hs = s + ds;
        while (_onLaudalla(hr, hs) && lauta[hr][hs] == 'X') {
          etuHyppy++;
          hr += dr;
          hs += ds;
        }
      }

      r = rivi - dr;
      s = sarake - ds;
      while (_onLaudalla(r, s) && lauta[r][s] == 'X') {
        maara++;
        r -= dr;
        s -= ds;
      }
      final bool takaAuki = _onLaudalla(r, s) && lauta[r][s] == '';
      if (takaAuki) avoimet++;

      int takaHyppy = 0;
      if (takaAuki) {
        int hr = r - dr;
        int hs = s - ds;
        while (_onLaudalla(hr, hs) && lauta[hr][hs] == 'X') {
          takaHyppy++;
          hr -= dr;
          hs -= ds;
        }
      }

      if (maara == 4 && avoimet >= 1) {
        loysiNelosen = true;
        uhatTassaSiirrossa++;
      } else if (maara == 3 && avoimet == 2) {
        uhatTassaSiirrossa++;
      }

      if (maara < 5 && max(etuHyppy, takaHyppy) > 0) {
        if (maara + max(etuHyppy, takaHyppy) >= 3) {
          loysiHyppyUhan = true;
        }
      }
    }

    if (uhatTassaSiirrossa >= 2) kaksoisUhat++;
    if (loysiHyppyUhan) hyppyUhat++;
    if (loysiNelosen) suoratNeloset++;
  }

  void kirjaaVastustajanSiirto(List<List<String>> lauta, int rivi, int sarake) {
    int uhat = 0;
    bool hyppyUhka = false;

    for (final suunta in suunnat) {
      final int dr = suunta.x;
      final int ds = suunta.y;

      int maara = 1;
      int avoimet = 0;

      int r = rivi + dr;
      int s = sarake + ds;
      while (_onLaudalla(r, s) && lauta[r][s] == 'O') {
        maara++;
        r += dr;
        s += ds;
      }
      final bool etuAuki = _onLaudalla(r, s) && lauta[r][s] == '';
      if (etuAuki) avoimet++;

      int etuHyppy = 0;
      if (etuAuki) {
        int hr = r + dr;
        int hs = s + ds;
        while (_onLaudalla(hr, hs) && lauta[hr][hs] == 'O') {
          etuHyppy++;
          hr += dr;
          hs += ds;
        }
      }

      r = rivi - dr;
      s = sarake - ds;
      while (_onLaudalla(r, s) && lauta[r][s] == 'O') {
        maara++;
        r -= dr;
        s -= ds;
      }
      final bool takaAuki = _onLaudalla(r, s) && lauta[r][s] == '';
      if (takaAuki) avoimet++;

      int takaHyppy = 0;
      if (takaAuki) {
        int hr = r - dr;
        int hs = s - ds;
        while (_onLaudalla(hr, hs) && lauta[hr][hs] == 'O') {
          takaHyppy++;
          hr -= dr;
          hs -= ds;
        }
      }

      if ((maara == 4 && avoimet >= 1) || (maara == 3 && avoimet == 2)) {
        uhat++;
      }
      if (maara < 5 &&
          max(etuHyppy, takaHyppy) > 0 &&
          maara + max(etuHyppy, takaHyppy) >= 3) {
        hyppyUhka = true;
      }
    }

    if (uhat >= 2) vastustajanKaksoisUhat++;
    if (hyppyUhka) vastustajanHyppyUhat++;
    if (uhat >= 1) torjumattomatUhat++;
  }

  void kirjaaEranTulos({required bool pelaajaVoitti}) {
    pelatutErat++;
    if (pelaajaVoitti) {
      voitetutErat++;
      voittoErienSiirtomaarat.add(_nykyisenEranSiirrot);
      if (_aloittikoPelaajaEran) {
        voitotAloittajana++;
      } else {
        voitotKakkosena++;
      }
    } else {
      tappioErienSiirtomaarat.add(_nykyisenEranSiirrot);
    }
  }

  bool _onLaudalla(int r, int s) => r >= 0 && r < koko && s >= 0 && s < koko;

  PelaajaAnalyysiRaportti muodostaRaportti({
    required String lopputulosPisteet,
    required int seTanErat,
  }) {
    final double keskustaOsuus = pelaajanSiirrotYhteensa == 0
        ? 0.0
        : (keskustaSiirrot / pelaajanSiirrotYhteensa) * 100.0;

    final double keskiSiirrot = voittoErienSiirtomaarat.isEmpty
        ? 0.0
        : voittoErienSiirtomaarat.reduce((a, b) => a + b) /
              voittoErienSiirtomaarat.length;

    final String arkkityyppi;
    final String kuvaus;
    final List<String> vahvuudet = [];

    if (kaksoisUhat >= 2 || hyppyUhat >= 4) {
      arkkityyppi = 'Taktinen Ansanrakentaja';
      kuvaus = 'Murroit Se-TÄ:n puolustuksen rakentamalla monisuuntaisia uhkia ja yllättäviä hyppyrivejä, joita tekoäly ei pystynyt peittämään yhdellä siirrolla.';
    } else if (keskustaOsuus >= 52.0) {
      arkkityyppi = 'Keskustan Hallitsija';
      kuvaus = 'Otit pelilaudan ytimen haltuusi heti alusta alkaen ja pakotit Se-TÄ:n reagoimaan omaan tempoosi koko ottelun ajan.';
    } else if (keskiSiirrot > 0 && keskiSiirrot <= 14.0) {
      arkkityyppi = 'Kylmäpäinen Viimeistelijä';
      kuvaus =
          'Pelasit erittäin suoraviivaisesti ja tehokkaasti – löysit voittolinjat keskimäärin vain ${keskiSiirrot.toStringAsFixed(1)} siirrolla per erä.';
    } else {
      arkkityyppi = 'Tasapainoinen Strategi';
      kuvaus = 'Yhdistit kurinalaisen puolustuksen ja kärsivällisen hyökkäyksen, minkä ansiosta Se-TÄ ei löytänyt aukkoja pelistäsi.';
    }

    if (kaksoisUhat > 0) {
      vahvuudet.add(
        'Loit $kaksoisUhat kaksoisuhkaa, joihin ei ollut yhtä puolustussiirtoa.',
      );
    }
    if (hyppyUhat >= 2) {
      vahvuudet.add(
        'Käytit $hyppyUhat katkonaista hyppyriviä Se-TÄ:n hämäämiseen.',
      );
    }
    if (voitotKakkosena > 0) {
      vahvuudet.add(
        'Voitit $voitotKakkosena erää myös kakkospelaajana (ilman aloitusvuoron etua).',
      );
    }
    if (keskustaOsuus >= 45.0) {
      vahvuudet.add(
        'Hallitsit keskustaa (${keskustaOsuus.toStringAsFixed(0)} % siirroistasi keskialueella).',
      );
    }
    if (vahvuudet.isEmpty) {
      vahvuudet.add('Pelasit virheettömän peruspelin ilman turhia riskejä.');
    }

    return PelaajaAnalyysiRaportti(
      arkkityyppi: arkkityyppi,
      kuvaus: kuvaus,
      lopputulosPisteet: lopputulosPisteet,
      seTanErat: seTanErat,
      pelatutErat: pelatutErat,
      voitetutErat: voitetutErat,
      keskiSiirrotVoittoerissa: keskiSiirrot,
      keskustaOsuus: keskustaOsuus,
      kaksoisUhat: kaksoisUhat,
      hyppyUhat: hyppyUhat,
      voitotKakkosena: voitotKakkosena,
      vahvuudet: vahvuudet,
    );
  }

  PelaajaAnalyysiRaportti muodostaKehitysRaportti({
    required String tasoNimi,
    required String lopputulosPisteet,
  }) {
    final double keskustaOsuus = pelaajanSiirrotYhteensa == 0
        ? 0.0
        : (keskustaSiirrot / pelaajanSiirrotYhteensa) * 100.0;

    final double keskiTappioSiirrot = tappioErienSiirtomaarat.isEmpty
        ? 0.0
        : tappioErienSiirtomaarat.reduce((a, b) => a + b) /
              tappioErienSiirtomaarat.length;

    final String paateema;
    final String kuvaus;
    final List<String> kehityskohteet = [];

    if (vastustajanKaksoisUhat >= 2) {
      paateema = 'Kaksoisuhkien ennakointi';
      kuvaus =
          'Äijä pääsi rakentamaan risteäviä uhkia ($vastustajanKaksoisUhat kpl), joita ei voi enää estää yhdellä siirrolla.';
    } else if (keskustaOsuus < 40.0) {
      paateema = 'Keskikentän hallinta alussa';
      kuvaus =
          'Vain ${keskustaOsuus.toStringAsFixed(0)} % siirroistasi osui keskialueelle, jolloin Äijä sai tilaa rakentaa pidempiä linjoja.';
    } else if (kaksoisUhat == 0 && suoratNeloset <= 1) {
      paateema = 'Oman hyökkäyspaineen luonti';
      kuvaus = 'Keskityit liikaa puolustamaan Äijän siirtoja – omia kaksoisuhkia syntyi 0 kpl, joten Äijä sai pitää aloitteen.';
    } else {
      paateema = 'Ratkaisevien kolmosten tukkiminen';
      kuvaus = 'Pelasit tasaisen ottelun, mutta Äijän avoimet kolmen suoran alut pääsivät kehittymään voittolinjoiksi.';
    }

    if (vastustajanKaksoisUhat > 0) {
      kehityskohteet.add(
        'Tunnista risteävät linjat ajoissa: Äijä loi $vastustajanKaksoisUhat kaksoisuhkaa.',
      );
    }
    if (vastustajanHyppyUhat >= 2) {
      kehityskohteet.add(
        'Varo katkonaisia hyppyrivejä (esim. OO_O): Äijä käytti niitä $vastustajanHyppyUhat kertaa.',
      );
    }
    if (keskustaOsuus < 45.0) {
      kehityskohteet.add(
        'Pidä avaus- ja keskivaiheen siirrot lähempänä keskustaa (nyt ${keskustaOsuus.toStringAsFixed(0)} %).',
      );
    }
    if (kaksoisUhat == 0) {
      kehityskohteet.add(
        'Rakenna omia kaksoisuhkia – pelkkä yksittäisten rivien jatkaminen on helppo tukkia.',
      );
    }
    if (keskiTappioSiirrot > 0 && keskiTappioSiirrot <= 11.0) {
      kehityskohteet.add(
        'Hidasta hieman avausvaihetta: tappioerät ratkesivat keskimäärin jo ${keskiTappioSiirrot.toStringAsFixed(1)} siirrossa.',
      );
    }
    if (kehityskohteet.isEmpty) {
      kehityskohteet.add(
        'Hio loppupelin tarkkuutta: pidä huoli, ettei vastustajalle jää kahta vapaata päätä kolmen suoraan.',
      );
    }
    return PelaajaAnalyysiRaportti(
      arkkityyppi: paateema,
      kuvaus: kuvaus,
      lopputulosPisteet: '$tasoNimi ($lopputulosPisteet)',
      seTanErat: 0,
      pelatutErat: pelatutErat,
      voitetutErat: voitetutErat,
      keskiSiirrotVoittoerissa: keskiTappioSiirrot,
      keskustaOsuus: keskustaOsuus,
      kaksoisUhat: kaksoisUhat,
      hyppyUhat: hyppyUhat,
      voitotKakkosena: voitotKakkosena,
      vahvuudet: kehityskohteet,
    );
  }
}

class PelaajaAnalyysiRaportti {
  final String arkkityyppi;
  final String kuvaus;
  final String lopputulosPisteet;
  final int seTanErat;
  final int pelatutErat;
  final int voitetutErat;
  final double keskiSiirrotVoittoerissa;
  final double keskustaOsuus;
  final int kaksoisUhat;
  final int hyppyUhat;
  final int voitotKakkosena;
  final List<String> vahvuudet;
  const PelaajaAnalyysiRaportti({
    required this.arkkityyppi,
    required this.kuvaus,
    required this.lopputulosPisteet,
    required this.seTanErat,
    required this.pelatutErat,
    required this.voitetutErat,
    required this.keskiSiirrotVoittoerissa,
    required this.keskustaOsuus,
    required this.kaksoisUhat,
    required this.hyppyUhat,
    required this.voitotKakkosena,
    required this.vahvuudet,
  });
  String muodostaTeksti() {
    final buffer = StringBuffer()
      ..writeln('ÄIJÄSHAKKI – SUURMESTARIN PELITYYLIANALYYSI')
      ..writeln(
        'Ottelun tulos: $lopputulosPisteet (Se-TÄ: $seTanErat opittua erää)',
      )
      ..writeln('Pelaajatyyppi: $arkkityyppi')
      ..writeln(kuvaus)
      ..writeln('')
      ..writeln('Keskeiset tilastot:')
      ..writeln(
        '• Keskimäärin siirtoja voittoerässä: ${keskiSiirrotVoittoerissa.toStringAsFixed(1)}',
      )
      ..writeln('• Keskustan hallinta: ${keskustaOsuus.toStringAsFixed(0)} %')
      ..writeln('• Kaksoisuhat: $kaksoisUhat kpl • Hyppyrivit: $hyppyUhat kpl')
      ..writeln('• Voitot kakkospelaajana: $voitotKakkosena kpl')
      ..writeln('')
      ..writeln('Vahvuudet:');
    for (final v in vahvuudet) {
      buffer.writeln('• $v');
    }
    return buffer.toString();
  }
}

class SuurmestariAnalyysiDialogi extends StatelessWidget {
  final PelaajaAnalyysiRaportti raportti;
  const SuurmestariAnalyysiDialogi({super.key, required this.raportti});
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.emoji_events, color: Colors.amber, size: 28),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Suurmestarin Pelityylianalyysi',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.deepPurple.shade700,
                      Colors.indigo.shade700,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OTTELUVOITTO ${raportti.lopputulosPisteet} • SE-TÄ (${raportti.seTanErat} ERÄÄ)',
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      raportti.arkkityyppi,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      raportti.kuvaus,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _tilastoLaatikko(
                    'Siirrot / voitto',
                    raportti.keskiSiirrotVoittoerissa.toStringAsFixed(1),
                    Icons.speed,
                  ),
                  const SizedBox(width: 8),
                  _tilastoLaatikko(
                    'Keskusta',
                    '${raportti.keskustaOsuus.toStringAsFixed(0)} %',
                    Icons.center_focus_strong,
                  ),
                  const SizedBox(width: 8),
                  _tilastoLaatikko(
                    'Kaksoisuhat',
                    '${raportti.kaksoisUhat} kpl',
                    Icons.call_split,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Ratkaisevat vahvuutesi:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 6),
              ...raportti.vahvuudet.map(
                (v) => Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 17,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          v,
                          style: const TextStyle(fontSize: 13, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(
              ClipboardData(text: raportti.muodostaTeksti()),
            );
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Analyysi kopioitu leikepöydälle!'),
                  duration: Duration(seconds: 2),
                ),
              );
            }
          },
          icon: const Icon(Icons.copy, size: 16),
          label: const Text('Kopioi analyysi'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hienoa!'),
        ),
      ],
    );
  }

  Widget _tilastoLaatikko(String otsikko, String arvo, IconData ikoni) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.indigo.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.indigo.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Icon(ikoni, size: 18, color: Colors.indigo),
            const SizedBox(height: 4),
            Text(
              arvo,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Colors.black87,
              ),
            ),
            Text(
              otsikko,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class KehittamiskohdeDialogi extends StatelessWidget {
  final PelaajaAnalyysiRaportti raportti;
  const KehittamiskohdeDialogi({super.key, required this.raportti});
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.insights, color: Colors.deepOrange, size: 26),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Ottelun kehittämiskohteet',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.orange.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      raportti.lopputulosPisteet.toUpperCase(),
                      style: TextStyle(
                        color: Colors.deepOrange.shade800,
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pääkohde: ${raportti.arkkityyppi}',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      raportti.kuvaus,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Vinkit seuraavaan otteluun:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 6),
              ...raportti.vahvuudet.map(
                (v) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.arrow_circle_right,
                        color: Colors.deepOrange,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          v,
                          style: const TextStyle(fontSize: 13, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Selvä, kohti revanssia!'),
        ),
      ],
    );
  }
}
