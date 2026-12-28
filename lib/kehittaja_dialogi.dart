import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'seta_tekoaly.dart';

class KehittajaDialogi extends StatelessWidget {
  final SeTaMuisti seTaMuisti;
  final int avattuTaso;
  final VoidCallback onKaynnistaNaytosottelu;
  final Future<void> Function() onNollaaSeTa;
  final Future<void> Function() onNollaaEdistyminen;
  final Future<void> Function(SeTaMuisti) onPaivitaSeTaMuisti;

  const KehittajaDialogi({
    super.key,
    required this.seTaMuisti,
    required this.avattuTaso,
    required this.onKaynnistaNaytosottelu,
    required this.onNollaaSeTa,
    required this.onNollaaEdistyminen,
    required this.onPaivitaSeTaMuisti,
  });

  Widget _kehittajaValintaNappi({
    required String merkki,
    required String otsikko,
    required String kuvaus,
    required Color vari,
    required VoidCallback onTap,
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
            side: BorderSide(
              color: vari.withValues(alpha: 0.35),
              width: 1.5,
            ),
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
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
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
    final p = seTaMuisti.painot;
    return Dialog(
      backgroundColor: const Color(0xFFF4F6FA),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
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
                            'Kehittäjä',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Colors.blueGrey,
                            ),
                          ),
                          Text(
                            'Se-TÄ:n opetus ja järjestelmätyökalut',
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
                      onPressed: () => Navigator.of(context).pop(),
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
                      Text(
                        'Se-TÄ • ${seTaMuisti.tasoNimi} • Opitut erät: ${seTaMuisti.pelatutErat} (Tappio: ${seTaMuisti.tappioProsentti.toStringAsFixed(1)} %)',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'H: ${(p['hyokkaysKerroin'] ?? 1.0).toStringAsFixed(2)} • '
                        'P: ${(p['puolustusKerroin'] ?? 1.0).toStringAsFixed(2)} • '
                        'Kaks: ${(p['kaksoisuhkaKerroin'] ?? 1.0).toStringAsFixed(2)} • '
                        'Hyppy: ${(p['hyppyriviKerroin'] ?? 1.0).toStringAsFixed(2)} • '
                        'Kesk: ${(p['keskustaKerroin'] ?? 1.0).toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Colors.black87,
                        ),
                      ),

                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _kehittajaValintaNappi(
                  merkki: '1',
                  otsikko: 'Äijä vs. Se-TÄ • Opetus & Näytös',
                  kuvaus: 'Käynnistä erä tai opeta Se-TÄ:tä 100 erää kerrallaan',
                  vari: Colors.purple,
                  onTap: () {
                    Navigator.of(context).pop();
                    onKaynnistaNaytosottelu();
                  },
                ),
                const SizedBox(height: 10),
                _kehittajaValintaNappi(
                  merkki: '2',
                  otsikko: 'Kopioi Se-TÄ:n kertoimet',
                  kuvaus: 'Kopioi opitut arvot leikepöydälle koodiin tallennusta varten',
                  vari: Colors.teal,
                  onTap: () async {
                    await Clipboard.setData(
                      ClipboardData(text: seTaMuisti.toJsonString()),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Se-TÄ:n arvot kopioitu leikepöydälle!'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 10),
                _kehittajaValintaNappi(
                  merkki: '3',
                  otsikko: 'Nollaa Se-TÄ:n muisti',
                  kuvaus: 'Palauta kertoimet ja opitut erät oletusalkuarvoihin',
                  vari: Colors.deepOrange,
                  onTap: () async {
                    await onNollaaSeTa();
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
                const SizedBox(height: 10),
                _kehittajaValintaNappi(
                  merkki: '4',
                  otsikko: 'Nollaa pelaajan tasot',
                  kuvaus: 'Lukitse Mestari- ja Suurmestari-tasot takaisin alkuun',
                  vari: Colors.brown,
                  onTap: () async {
                    await onNollaaEdistyminen();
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
