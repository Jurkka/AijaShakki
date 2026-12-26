import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'seta_tekoaly.dart';

class KehittajaDialogi extends StatefulWidget {
  final SeTaMuisti seTaMuisti;
  final int avattuTaso;
  final VoidCallback onKaynnistaNaytosottelu;
  final VoidCallback onNollaaSeTa;
  final VoidCallback onNollaaEdistyminen;
  final Future<void> Function(SeTaMuisti uusiMuisti) onPaivitaSeTaMuisti;

  const KehittajaDialogi({
    super.key,
    required this.seTaMuisti,
    required this.avattuTaso,
    required this.onKaynnistaNaytosottelu,
    required this.onNollaaSeTa,
    required this.onNollaaEdistyminen,
    required this.onPaivitaSeTaMuisti,
  });

  @override
  State<KehittajaDialogi> createState() => _KehittajaDialogiState();
}

class _KehittajaDialogiState extends State<KehittajaDialogi> {
  late TextEditingController _jsonController;
  String? _ilmoitus;

  @override
  void initState() {
    super.initState();
    _jsonController = TextEditingController(
      text: widget.seTaMuisti.toJsonString(),
    );
  }

  @override
  void dispose() {
    _jsonController.dispose();
    super.dispose();
  }

  Future<void> _kopioiLeikepoydalle() async {
    final json = widget.seTaMuisti.toJsonString();
    _jsonController.text = json;
    await Clipboard.setData(ClipboardData(text: json));
    setState(() {
      _ilmoitus = 'Parametrit kopioitu leikepöydälle!';
    });
  }

  Future<void> _tallennaJsonMuistiin() async {
    try {
      final ladattu = SeTaMuisti.fromJsonString(_jsonController.text.trim());
      await widget.onPaivitaSeTaMuisti(ladattu);
      setState(() {
        _ilmoitus = 'Se-TÄ:n parametrit tallennettu onnistuneesti!';
      });
    } catch (e) {
      setState(() {
        _ilmoitus = 'Virheellinen JSON-muoto! Tarkista syöte.';
      });
    }
  }

  void _naytaStrategiaYhteenveto() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.psychology, color: Colors.indigo),
            SizedBox(width: 8),
            Expanded(child: Text('Äijän ja Se-TÄ:n strategiat')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _strategiaKappale(
                '1. Äijä (Sääntöpohjainen tekoäly)',
                '• Kiinteä pisteytyspohjainen tekoäly, joka ei opi peleistä.\n'
                    '• Katsoo 1 siirron eteenpäin ja arvioi suorat rivit (2–5 merkkiä) sekä avoimet päät.\n'
                    '• Harjoittelu: painottaa hyökkäystä (0.72) yli puolustuksen (0.45) ja valitsee satunnaisesti top-3 siirrosta.\n'
                    '• Haastaja (5 min): tasapainoinen (1.0 / 0.90), tekee 25 % todennäköisyydellä 2. parhaan siirron.\n'
                    '• Mestari (3 min): 0 % satunnaisuutta, vahva hyökkäys (1.25) ja puolustus (1.15) + keskustabonus.',
              ),
              const SizedBox(height: 12),
              _strategiaKappale(
                '2. Se-TÄ (Oppiva ja mukautuva tekoäly)',
                '• Säätää 5 kerrointa pelattujen erien perusteella: hyökkäys, puolustus, kaksoisuhka, keskusta ja hyppyrivit.\n'
                    '• 2 siirron taktinen silmä: tarkistaa top-5 siirroille vastustajan parhaan vastauksen välttääkseen ansat.\n'
                    '• Hyppyrivit: tunnistaa myös katkonaiset uhat (esim. XX_XX).\n'
                    '• Kaksoisuhat: suosii ruutuja, jotka luovat tai estävät kaksi uhkaa yhtä aikaa.\n'
                    '• Dynaaminen kurinalaisuus: satunnainen kokeilu kutistuu automaattisesti tappioprosentin laskiessa.',
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Sulje'),
          ),
        ],
      ),
    );
  }

  Widget _strategiaKappale(String otsikko, String teksti) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.indigo.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.indigo.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            otsikko,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Colors.indigo,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            teksti,
            style: const TextStyle(fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muisti = widget.seTaMuisti;
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.developer_mode, color: Colors.deepPurple),
          SizedBox(width: 8),
          Text('Kehittäjävalikko'),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Se-TÄ: ${muisti.tasoNimi}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.purple,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pelatut erät: ${muisti.pelatutErat} (V: ${muisti.voitot}, T: ${muisti.tasapelit}, H: ${muisti.tappiot})\n'
                      'Nykykunto tappio-%: ${muisti.tappioProsentti.toStringAsFixed(1)} %\n'
                      'Kertoimet: H=${muisti.painot['hyokkaysKerroin']!.toStringAsFixed(2)}, '
                      'P=${muisti.painot['puolustusKerroin']!.toStringAsFixed(2)}, '
                      '2U=${muisti.painot['kaksoisuhkaBonus']!.toStringAsFixed(2)}, '
                      'K=${muisti.painot['keskustaKerroin']!.toStringAsFixed(2)}, '
                      'HY=${muisti.painot['hyppyKerroin']!.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onKaynnistaNaytosottelu();
                },
                icon: const Icon(Icons.school),
                label: const Text('Äijä vs. Se-TÄ • Koulutus & näytösottelu'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.purple,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _naytaStrategiaYhteenveto,
                icon: const Icon(Icons.menu_book),
                label: const Text('Strategiayhteenveto (Äijä & Se-TÄ)'),
              ),
              const Divider(height: 24),
              const Text(
                'Se-TÄ:n parametrien tallennus ja palautus (JSON):',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _jsonController,
                maxLines: 4,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _kopioiLeikepoydalle,
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Kopioi JSON'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: _tallennaJsonMuistiin,
                      icon: const Icon(Icons.save, size: 16),
                      label: const Text('Tallenna parametrit'),
                    ),
                  ),
                ],
              ),
              if (_ilmoitus != null) ...[
                const SizedBox(height: 6),
                Text(
                  _ilmoitus!,
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ],
              const Divider(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () {
                        widget.onNollaaSeTa();
                        setState(() {
                          _jsonController.text =
                              widget.seTaMuisti.toJsonString();
                          _ilmoitus = 'Se-TÄ:n muisti nollattu.';
                        });
                      },
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.red, size: 18),
label: const Text(
'Nollaa Se-TÄ',
style: TextStyle(color: Colors.red, fontSize: 12.5),
),
),
),
Expanded(
child: TextButton.icon(
onPressed: () {
widget.onNollaaEdistyminen();
setState(() {
_ilmoitus = 'Avatut tasot palautettu alkuun.';
});
},
icon: const Icon(Icons.lock_reset,
color: Colors.orange, size: 18),
label: const Text(
'Lukitse tasot (1–2)',
style: TextStyle(color: Colors.orange, fontSize: 12.5),
),
),
),
],
),
],
),
),
),
actions: [
TextButton(
onPressed: () => Navigator.of(context).pop(),
child: const Text('Valmis'),
),
],
);
}
}