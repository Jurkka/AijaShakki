import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'seta_tekoaly.dart';

class KehittajaDialogi extends StatefulWidget {
  final SeTaMuisti seTaMuisti;
  final SeTaMuisti Function()? haeTuoreMuisti;
  final int avattuTaso;
  final Future<void> Function(
    int erienMaara, {
    OpetusVastustaja vastustaja,
    void Function(int tehty, int yhteensa, double tappioPros)? onEdistyminen,
  })
  onOpetaSeTa;
  final Future<String> Function(
    OpetusVastustaja vastustaja, {
    double? otteluVoittoTavoite,
  })
  onLokitettuOttelu;
  final Future<void> Function() onNollaaSeTa;
  final Future<void> Function() onNollaaEdistyminen;
  final Future<void> Function(SeTaMuisti) onPaivitaSeTaMuisti;

  const KehittajaDialogi({
    super.key,
    required this.seTaMuisti,
    required this.haeTuoreMuisti,
    required this.avattuTaso,
    required this.onOpetaSeTa,
    required this.onLokitettuOttelu,
    required this.onNollaaSeTa,
    required this.onNollaaEdistyminen,
    required this.onPaivitaSeTaMuisti,
  });

  @override
  State<KehittajaDialogi> createState() => _KehittajaDialogiState();
}

class _KehittajaDialogiState extends State<KehittajaDialogi> {
  // Vaihda tähän 3.0 kun haluat ajaa lokitetun 3 voiton ottelun (null = 1 erä)
  static const double? _lokitusVoittoTavoite = null;

  late Map<String, double> _alkuPainot;
  final List<double> _tappioHistoria = [];
  bool _opetusKaynnissa = false;
  int _opetetutNyt = 0;
  int _tavoiteNyt = 0;
  SeTaMuisti get _muisti => widget.haeTuoreMuisti?.call() ?? widget.seTaMuisti;
  OpetusVastustaja _valittuVastustaja = OpetusVastustaja.kaikki;

  @override
  void initState() {
    super.initState();
    _alkuPainot = Map<String, double>.from(widget.seTaMuisti.painot);
    _tappioHistoria.add(widget.seTaMuisti.tappioProsentti);
  }

  Future<void> _ajaOpetus(int erat) async {
    if (_opetusKaynnissa) return;
    setState(() {
      _opetusKaynnissa = true;
      _opetetutNyt = 0;
      _tavoiteNyt = erat;
      _alkuPainot = Map<String, double>.from(widget.seTaMuisti.painot);
      if (_tappioHistoria.isEmpty) {
        _tappioHistoria.add(widget.seTaMuisti.tappioProsentti);
      }
    });

    await widget.onOpetaSeTa(
      erat,
      vastustaja: _valittuVastustaja,
      onEdistyminen: (tehty, yhteensa, tappioPros) {
        if (!mounted) return;
        setState(() {
          _opetetutNyt = tehty;
          _tavoiteNyt = yhteensa;
          _tappioHistoria.add(tappioPros);
          if (_tappioHistoria.length > 60) {
            _tappioHistoria.removeAt(0);
          }
        });
      },
    );

    if (mounted) {
      setState(() {
        _opetusKaynnissa = false;
      });
    }
  }

  Future<void> _ajaLokitus() async {
    if (_opetusKaynnissa) return;
    setState(() {
      _opetusKaynnissa = true;
      _alkuPainot = Map<String, double>.from(widget.seTaMuisti.painot);
    });

    final OpetusVastustaja kohde = _valittuVastustaja == OpetusVastustaja.kaikki
        ? OpetusVastustaja.aija
        : _valittuVastustaja;

    final String lokiTeksti = await widget.onLokitettuOttelu(
      kohde,
      otteluVoittoTavoite: _lokitusVoittoTavoite,
    );

    if (!mounted) return;
    setState(() {
      _opetusKaynnissa = false;
      _tappioHistoria.add(widget.seTaMuisti.tappioProsentti);
      if (_tappioHistoria.length > 60) {
        _tappioHistoria.removeAt(0);
      }
    });

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          _lokitusVoittoTavoite == null
              ? 'Lokitettu erä • ${kohde.lyhytNimi}'
              : 'Lokitettu ottelu • ${kohde.lyhytNimi}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 480,
          height: 380,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E2E),
              borderRadius: BorderRadius.circular(12),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                lokiTeksti.isEmpty ? 'Ei lokitapahtumia.' : lokiTeksti,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  color: Color(0xFFE0E6F0),
                  height: 1.35,
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Sulje'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Kopioi loki'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: lokiTeksti));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Tapahtumaloki kopioitu leikepöydälle!'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _tuoJsonLeikepoydalta() async {
    try {
      final clipData = await Clipboard.getData(Clipboard.kTextPlain);
      final teksti = clipData?.text?.trim() ?? '';
      if (teksti.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Leikepöytä on tyhjä! Kopioi ensin JSON-teksti.'),
              duration: Duration(seconds: 2),
            ),
          );
        }
        return;
      }

      final tuotuMuisti = SeTaMuisti.fromJsonString(teksti);
      await widget.onPaivitaSeTaMuisti(tuotuMuisti);

      if (mounted) {
        setState(() {
          _alkuPainot = Map<String, double>.from(tuotuMuisti.painot);
          _tappioHistoria
            ..clear()
            ..add(tuotuMuisti.tappioProsentti);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Profiili tuotu onnistuneesti (${tuotuMuisti.pelatutErat} erää, taso ${tuotuMuisti.nykyinenTaso})!',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Virheellinen JSON-muoto leikepöydällä!'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Widget _rakennaNumeerinenKerroinRivi(String avain, String otsikko) {
    final double nykyinen = _muisti.painot[avain] ?? 1.25;
    final double alku = _alkuPainot[avain] ?? nykyinen;
    final double muutos = nykyinen - alku;
    final String muutosTeksti = muutos >= 0
        ? '+${muutos.toStringAsFixed(3)}'
        : muutos.toStringAsFixed(3);
    final Color vari = muutos > 0.001
        ? Colors.green.shade700
        : (muutos < -0.001 ? Colors.deepOrange : Colors.black54);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            otsikko,
            style: const TextStyle(fontSize: 12, color: Colors.black87),
          ),
          Row(
            children: [
              Text(
                nykyinen.toStringAsFixed(3),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 62,
                child: Text(
                  '($muutosTeksti)',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: vari,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kehittajaValintaNappi({
    required String merkki,
    required String otsikko,
    required String kuvaus,
    required Color vari,
    required VoidCallback? onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: vari,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: vari.withValues(alpha: 0.35), width: 1.5),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: vari.withValues(alpha: 0.12),
              foregroundColor: vari,
              child: Text(
                merkki,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    otsikko,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    kuvaus,
style: const TextStyle(fontSize: 12, color: Colors.black54),
),
],
),
),
const Icon(Icons.arrow_forward_ios, size: 15),
],
),
),
);
}
@override
Widget build(BuildContext context) {
final muisti = _muisti;
final double kokonaisVoittoPros = muisti.pelatutErat == 0
? 0.0
: (muisti.voitot / muisti.pelatutErat) * 100.0;
final double kokonaisTappioPros = muisti.pelatutErat == 0
? 0.0
: (muisti.tappiot / muisti.pelatutErat) * 100.0;
final double kokonaisTasaPros = muisti.pelatutErat == 0
? 0.0
: (muisti.tasapelit / muisti.pelatutErat) * 100.0;
final double viime50TasaPros = muisti.viimeisetTulokset.isEmpty
? 0.0
: (muisti.viimeisetTulokset.where((t) => t == 0).length /
muisti.viimeisetTulokset.length) *
100.0;
final int kirjattuTappiot =
muisti.tappiotAijaAloitti + muisti.tappiotSetaAloitti;
return Dialog(
backgroundColor: const Color(0xFFF4F6FA),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
child: ConstrainedBox(
constraints: const BoxConstraints(maxWidth: 460),
child: Padding(
padding: const EdgeInsets.all(22.0),
child: SingleChildScrollView(
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Row(
children: [
const CircleAvatar(
backgroundColor: Colors.blueGrey,
foregroundColor: Colors.white,
child: Icon(Icons.developer_mode),
),
const SizedBox(width: 12),
const Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'Kehittäjä • v3.1',
style: TextStyle(
fontSize: 22,
fontWeight: FontWeight.w900,
color: Colors.blueGrey,
),
),
Text(
'Se-TÄ:n opetus, parametrit ja diagnostiikka',
style: TextStyle(
fontSize: 12.5,
color: Colors.black54,
),
),
],
),
),
IconButton(
icon: const Icon(Icons.close),
tooltip: 'Sulje',
onPressed: _opetusKaynnissa
? null
: () => Navigator.of(context).pop(),
),
],
),
const SizedBox(height: 14),
Container(
width: double.infinity,
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(14),
border: Border.all(
color: Colors.purple.withValues(alpha: 0.25),
),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text(
'Erät yhteensä: ${muisti.pelatutErat}',
style: const TextStyle(
fontWeight: FontWeight.bold,
fontSize: 13,
color: Colors.purple,
fontFeatures: [FontFeature.tabularFigures()],
),
),
Text(
'Tappio (50 erää): ${muisti.tappioProsentti.toStringAsFixed(1)} %',
style: const TextStyle(
fontWeight: FontWeight.bold,
fontSize: 12.5,
color: Colors.indigo,
fontFeatures: [FontFeature.tabularFigures()],
),
),
],
),
const SizedBox(height: 8),
const Text(
'Tappioprosentin kehitys (liukuva 50 erää)',
style: TextStyle(
fontSize: 11,
fontWeight: FontWeight.w600,
color: Colors.black54,
),
),
const SizedBox(height: 4),
SizedBox(
height: 88,
width: double.infinity,
child: CustomPaint(
painter: _TappioGraafiPainter(
pisteet: List.from(_tappioHistoria),
),
),
),
const Divider(height: 16),
Text(
'Parametrit • Profiili: ${muisti.viimeisinVastustajaTyyppi.nimi}',
style: const TextStyle(
fontSize: 11.5,
fontWeight: FontWeight.bold,
color: Colors.black87,
),
),
const SizedBox(height: 4),
_rakennaNumeerinenKerroinRivi(
'hyokkaysKerroin',
'Hyökkäys',
),
_rakennaNumeerinenKerroinRivi(
'puolustusKerroin',
'Puolustus',
),
_rakennaNumeerinenKerroinRivi(
'keskustaKerroin',
'Keskusta',
),
_rakennaNumeerinenKerroinRivi(
'kaksoisuhkaBonus',
'Kaksoisuhka',
),
_rakennaNumeerinenKerroinRivi(
'hyppyKerroin',
'Hyppyrivit',
),
const Divider(height: 16),
Text(
'3.0 Diagnostiikka • Uniikit opetuserät: ${muisti.uniikkiusProsentti.toStringAsFixed(1)} % (${muisti.uniikitOpetusErat}/${muisti.opetusEratYhteensa})',
style: const TextStyle(
fontWeight: FontWeight.bold,
fontSize: 11.5,
color: Colors.indigo,
),
),
const SizedBox(height: 3),
Text(
'Koko historia: Voitot ${muisti.voitot} (${kokonaisVoittoPros.toStringAsFixed(1)} %) • '
'Tasan ${muisti.tasapelit} (${kokonaisTasaPros.toStringAsFixed(1)} %) • '
'Tappiot ${muisti.tappiot} (${kokonaisTappioPros.toStringAsFixed(1)} %)',
style: const TextStyle(
fontSize: 11,
fontWeight: FontWeight.w600,
color: Colors.black87,
),
),
const SizedBox(height: 2),
Text(
'Viimeiset 50 erää: Voitto ${muisti.voittoProsentti.toStringAsFixed(1)} % • '
'Tasan ${viime50TasaPros.toStringAsFixed(1)} % • '
'Tappio ${muisti.tappioProsentti.toStringAsFixed(1)} %',
style: const TextStyle(
fontSize: 11,
fontWeight: FontWeight.w600,
color: Colors.indigo,
),
),
if (kirjattuTappiot == 0)
const Text(
'Ei vielä kirjattuja tappioeriä 3.0-mittaristossa.',
style: TextStyle(fontSize: 11, color: Colors.black54),
)
else
Text(
'Tappiot ($kirjattuTappiot kpl): Vastustaja aloitti ${muisti.tappiotAijaAloitti} • Se-TÄ aloitti ${muisti.tappiotSetaAloitti}\n'
'Kaksoisuhkaan: ${muisti.tappiotKaksoisuhkaan} • Keskim. siirrot: ${muisti.keskiTappioPituus.toStringAsFixed(1)}\n'
'Vaihe: Alku ${muisti.tappiotAlkupelissa} • Keski ${muisti.tappiotKeskipelissa} • Loppu ${muisti.tappiotLoppupelissa}',
style: const TextStyle(
fontSize: 11,
color: Colors.black87,
height: 1.35,
),
),
],
),
),
const SizedBox(height: 14),
Align(
alignment: Alignment.centerLeft,
child: Text(
'Opetusvastustaja: ${_valittuVastustaja.kuvaus}',
style: const TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: Colors.black87,
),
),
),
const SizedBox(height: 6),
Wrap(
spacing: 6,
runSpacing: 6,
children: OpetusVastustaja.values.map((v) {
final valittu = _valittuVastustaja == v;
return ChoiceChip(
label: Text(
v.lyhytNimi,
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: valittu ? Colors.white : Colors.purple,
),
),
selected: valittu,
selectedColor: Colors.purple,
backgroundColor: Colors.white,
onSelected: _opetusKaynnissa
? null
: (value) => setState(() => _valittuVastustaja = v),
);
}).toList(),
),
const SizedBox(height: 12),
if (_opetusKaynnissa)
Padding(
padding: const EdgeInsets.symmetric(vertical: 10),
child: Column(
children: [
LinearProgressIndicator(
value: _tavoiteNyt > 0
? (_opetetutNyt / _tavoiteNyt).clamp(0.0, 1.0)
: null,
color: Colors.purple,
),
const SizedBox(height: 8),
Text(
_tavoiteNyt > 0
? 'Opetetaan: $_opetetutNyt / $_tavoiteNyt erää (${_valittuVastustaja.lyhytNimi})'
: 'Ajetaan lokitettua peliä...',
style: const TextStyle(
fontSize: 12.5,
fontWeight: FontWeight.bold,
color: Colors.purple,
fontFeatures: [FontFeature.tabularFigures()],
),
),
],
),
)
else
Row(
children: [
Expanded(
child: FilledButton.icon(
onPressed: () => _ajaOpetus(100),
icon: const Icon(Icons.school, size: 16),
label: const Text(
'Opeta 100',
style: TextStyle(fontSize: 12.5),
),
style: FilledButton.styleFrom(
backgroundColor: Colors.purple,
padding: const EdgeInsets.symmetric(
horizontal: 8,
vertical: 12,
),
),
),
),
const SizedBox(width: 6),
Expanded(
child: FilledButton.tonalIcon(
onPressed: () => _ajaOpetus(500),
icon: const Icon(Icons.bolt, size: 16),
label: const Text(
'Opeta 500',
style: TextStyle(fontSize: 12.5),
),
style: FilledButton.styleFrom(
padding: const EdgeInsets.symmetric(
horizontal: 8,
vertical: 12,
),
),
),
),
const SizedBox(width: 6),
Expanded(
child: OutlinedButton.icon(
onPressed: _ajaLokitus,
icon: const Icon(Icons.receipt_long, size: 16),
label: Text(
_lokitusVoittoTavoite == null
? 'Lokita erä'
: 'Lokita ottelu',
style: const TextStyle(fontSize: 12.5),
),
style: OutlinedButton.styleFrom(
foregroundColor: Colors.indigo,
side: const BorderSide(color: Colors.indigo),
padding: const EdgeInsets.symmetric(
horizontal: 8,
vertical: 12,
),
),
),
),
],
),
const SizedBox(height: 10),
_kehittajaValintaNappi(
merkki: '1',
otsikko: 'Kopioi Se-TÄ:n kertoimet ja diagnostiikka',
kuvaus: 'Kopioi opitut arvot leikepöydälle',
vari: Colors.teal,
onTap: _opetusKaynnissa
? null
: () async {
await Clipboard.setData(
ClipboardData(text: muisti.toJsonString()),
);
if (context.mounted) {
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text(
'Se-TÄ:n arvot kopioitu leikepöydälle!',
),
duration: Duration(seconds: 2),
),
);
}
},
),
const SizedBox(height: 10),
_kehittajaValintaNappi(
merkki: '2',
otsikko: 'Tuo Se-TÄ:n kertoimet leikepöydältä (JSON)',
kuvaus: 'Liitä aiemmin tallennettu profiili leikepöydältä',
vari: Colors.green.shade700,
onTap: _opetusKaynnissa ? null : _tuoJsonLeikepoydalta,
),
const SizedBox(height: 10),
_kehittajaValintaNappi(
merkki: '3',
otsikko: 'Nollaa vain 3.0-diagnostiikka',
kuvaus: 'Säilytä kertoimet, tyhjennä tappio- ja uniikkiuslaskurit',
vari: Colors.indigo,
onTap: _opetusKaynnissa
? null
: () async {
muisti.nollaaDiagnostiikka();
await widget.onPaivitaSeTaMuisti(muisti);
if (context.mounted) {
setState(() {
_tappioHistoria
..clear()
..add(muisti.tappioProsentti);
});
}
},
),
const SizedBox(height: 10),
_kehittajaValintaNappi(
merkki: '4',
otsikko: 'Nollaa Se-TÄ:n koko muisti',
kuvaus: 'Palauta kertoimet ja opitut erät oletusalkuarvoihin',
vari: Colors.deepOrange,
onTap: _opetusKaynnissa
? null
: () async {
await widget.onNollaaSeTa();
if (context.mounted) {
setState(() {
_alkuPainot = Map<String, double>.from(
_muisti.painot,
);
_tappioHistoria
..clear()
..add(_muisti.tappioProsentti);
});
}
},
),
const SizedBox(height: 10),
_kehittajaValintaNappi(
merkki: '5',
otsikko: 'Nollaa pelaajan tasot',
kuvaus:
'Lukitse Mestari- ja Suurmestari-tasot takaisin alkuun',
vari: Colors.brown,
onTap: _opetusKaynnissa
? null
: () async {
await widget.onNollaaEdistyminen();
if (context.mounted) Navigator.of(context).pop();
},
),
],
),
),
),
),
);
}
}
class _TappioGraafiPainter extends CustomPainter {
  final List<double> pisteet;
  _TappioGraafiPainter({required this.pisteet});

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFF8F9FC);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      bgPaint,
    );
    final gridPaint = Paint()
      ..color = Colors.black12
      ..strokeWidth = 1.0;
    const double maxY = 50.0;
    for (final arvo in [0.0, 25.0, 50.0]) {
      final double y = size.height - (arvo / maxY) * size.height;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final rajaPaint = Paint()
      ..color = Colors.green.withValues(alpha: 0.45)
      ..strokeWidth = 1.2;
    final double y20 = size.height - (20.0 / maxY) * size.height;
    canvas.drawLine(Offset(0, y20), Offset(size.width, y20), rajaPaint);
    if (pisteet.isEmpty) return;

    final linePaint = Paint()
      ..color = Colors.purple
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fillPaint = Paint()
      ..color = Colors.purple.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    final path = Path();
    final fillPath = Path();

    if (pisteet.length == 1) {
      final double y =
          size.height - (pisteet.first.clamp(0.0, maxY) / maxY) * size.height;
      canvas.drawCircle(
        Offset(size.width / 2, y),
        3.5,
        Paint()..color = Colors.purple,
      );
      return;
    }

    for (int i = 0; i < pisteet.length; i++) {
      final double x = (i / (pisteet.length - 1)) * size.width;
      final double clamped = min(maxY, max(0.0, pisteet[i]));
      final double y = size.height - (clamped / maxY) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();
    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);

    final double lastY =
        size.height - (pisteet.last.clamp(0.0, maxY) / maxY) * size.height;
    canvas.drawCircle(
      Offset(size.width - 2, lastY),
      3.5,
      Paint()..color = Colors.deepPurple,
    );
  }

  @override
  bool shouldRepaint(covariant _TappioGraafiPainter oldDelegate) => true;
}
