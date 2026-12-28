import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

class RetroAanet {
  bool mykistetty = true;
  bool onkoNhlTeema = false;
  final AudioPlayer _soitin = AudioPlayer();

  Future<void> _soitaTaajuudet(
    List<({double hz, int ms, double voimakkuus})> nuotit, {
    bool urkuSoundi = false,
    bool summeriSoundi = false,
  }) async {
    if (mykistetty) return;
    try {
      final wavData = _luoWav(
        nuotit,
        urkuSoundi: urkuSoundi,
        summeriSoundi: summeriSoundi,
      );
      await _soitin.stop();
      await _soitin.play(BytesSource(wavData));
    } catch (_) {}
  }

  void soitaPelaajaSiirto() {
    if (onkoNhlTeema) {
      // Napakka mailanisku + kiekon napsahdus
      _soitaTaajuudet([
        (hz: 210.0, ms: 28, voimakkuus: 0.24),
        (hz: 680.0, ms: 38, voimakkuus: 0.18),
      ], summeriSoundi: true);
      return;
    }
    _soitaTaajuudet([
      (hz: 440.00, ms: 55, voimakkuus: 0.16),
      (hz: 587.33, ms: 75, voimakkuus: 0.16),
    ]);
  }

  void soitaAijaSiirto() {
    if (onkoNhlTeema) {
      // Hieman matalampi kiekon osuma laitaan
      _soitaTaajuudet([
        (hz: 175.0, ms: 32, voimakkuus: 0.24),
        (hz: 520.0, ms: 42, voimakkuus: 0.18),
      ], summeriSoundi: true);
      return;
    }
    _soitaTaajuudet([
      (hz: 329.63, ms: 60, voimakkuus: 0.16),
      (hz: 261.63, ms: 85, voimakkuus: 0.16),
    ]);
  }

  void soitaEraVoitto() {
    if (onkoNhlTeema) {
      // Klassinen jäähalliurkujen "Charge!"-fanfaari (G4 - C5 - E5 - G5 - E5 - G5)
      _soitaTaajuudet([
        (hz: 392.00, ms: 110, voimakkuus: 0.22),
        (hz: 523.25, ms: 110, voimakkuus: 0.23),
        (hz: 659.25, ms: 110, voimakkuus: 0.24),
        (hz: 783.99, ms: 210, voimakkuus: 0.26),
        (hz: 0.0, ms: 35, voimakkuus: 0.0),
        (hz: 659.25, ms: 115, voimakkuus: 0.24),
        (hz: 783.99, ms: 380, voimakkuus: 0.27),
      ], urkuSoundi: true);
      return;
    }
    _soitaTaajuudet([
      (hz: 440.00, ms: 90, voimakkuus: 0.18),
      (hz: 554.37, ms: 90, voimakkuus: 0.18),
      (hz: 659.25, ms: 90, voimakkuus: 0.18),
      (hz: 880.00, ms: 230, voimakkuus: 0.20),
    ]);
  }

  void soitaOtteluVoitto() {
    if (onkoNhlTeema) {
      // Maalisummeri + juhlavampi NHL-stadionurku-fanfaari
      _soitaTaajuudet([
        (hz: 110.00, ms: 340, voimakkuus: 0.25),
        (hz: 0.0, ms: 40, voimakkuus: 0.0),
        (hz: 392.00, ms: 110, voimakkuus: 0.23),
        (hz: 523.25, ms: 110, voimakkuus: 0.24),
        (hz: 659.25, ms: 110, voimakkuus: 0.25),
        (hz: 783.99, ms: 180, voimakkuus: 0.26),
        (hz: 659.25, ms: 100, voimakkuus: 0.24),
        (hz: 783.99, ms: 140, voimakkuus: 0.26),
        (hz: 1046.50, ms: 460, voimakkuus: 0.28),
      ], urkuSoundi: true);
      return;
    }
    _soitaTaajuudet([
      (hz: 440.00, ms: 100, voimakkuus: 0.19),
      (hz: 554.37, ms: 100, voimakkuus: 0.19),
      (hz: 659.25, ms: 100, voimakkuus: 0.19),
      (hz: 880.00, ms: 160, voimakkuus: 0.20),
      (hz: 659.25, ms: 100, voimakkuus: 0.18),
      (hz: 880.00, ms: 360, voimakkuus: 0.21),
    ]);
  }

  void soitaTappioTaiAikaLoppu() {
    if (onkoNhlTeema) {
      // Matala jäähallin eräsummeri
      _soitaTaajuudet([
        (hz: 116.54, ms: 620, voimakkuus: 0.25),
      ], summeriSoundi: true);
      return;
    }
    _soitaTaajuudet([
      (hz: 349.23, ms: 130, voimakkuus: 0.17),
      (hz: 329.63, ms: 130, voimakkuus: 0.17),
      (hz: 293.66, ms: 130, voimakkuus: 0.17),
      (hz: 220.00, ms: 280, voimakkuus: 0.17),
    ]);
  }

  void soitaNappi() {
    if (onkoNhlTeema) {
      // Lyhyt urku-kosketus
      _soitaTaajuudet([
        (hz: 523.25, ms: 55, voimakkuus: 0.16),
      ], urkuSoundi: true);
      return;
    }
    _soitaTaajuudet([(hz: 523.25, ms: 45, voimakkuus: 0.13)]);
  }

  void soitaVaroitusPiippaus() {
    if (onkoNhlTeema) {
      // Erotuomarin lyhyt pillinvihellys
      _soitaTaajuudet([
        (hz: 2650.0, ms: 65, voimakkuus: 0.12),
      ]);
      return;
    }
    _soitaTaajuudet([(hz: 659.25, ms: 45, voimakkuus: 0.11)]);
  }

  Uint8List _luoWav(
    List<({double hz, int ms, double voimakkuus})> nuotit, {
    bool urkuSoundi = false,
    bool summeriSoundi = false,
  }) {
    const int sampleRate = 22050;
    final List<int> naytteet = [];

    for (final nuotti in nuotit) {
      final int maara = (sampleRate * nuotti.ms / 1000).round();
      final int nousuMaara = min(180, (maara * 0.14).round());
      final int laskuMaara = min(450, (maara * 0.35).round());

      for (int i = 0; i < maara; i++) {
        final double t = i / sampleRate;
        double verhokyra = 1.0;
        if (i < nousuMaara) {
          verhokyra = i / nousuMaara;
        } else if (i > maara - laskuMaara) {
          verhokyra = max(0.0, (maara - i) / laskuMaara);
        }

        double aalto = 0.0;
        if (nuotti.hz > 0) {
          if (urkuSoundi) {
            // Hammond B3 / jäähalliurku: perustaajuus + yläsävelet + Leslie-vibrato
            final double vibrato = 1.0 + 0.004 * sin(2 * pi * 6.2 * t);
            final double f = nuotti.hz * vibrato;
            final double h1 = sin(2 * pi * f * t) * 0.50;
            final double h2 = sin(2 * pi * f * 2.0 * t) * 0.28;
            final double h3 = sin(2 * pi * f * 3.0 * t) * 0.14;
            final double h4 = sin(2 * pi * f * 4.0 * t) * 0.08;
            aalto = h1 + h2 + h3 + h4;
          } else if (summeriSoundi) {
            // Jyhkeä jäähallisummeri / mailanisku (kantti- ja sahalaita-sekoitus)
            final double vaihe = (nuotti.hz * t) % 1.0;
            final double saha = 2.0 * vaihe - 1.0;
            final double kantti = vaihe < 0.5 ? 1.0 : -1.0;
            final double sivu = sin(2 * pi * (nuotti.hz * 1.49) * t);
            aalto = (saha * 0.45) + (kantti * 0.35) + (sivu * 0.20);
          } else {
            // Alkuperäinen pehmeä retro-ääni
            final double vaihe = (nuotti.hz * t) % 1.0;
            final double kolmio = 4.0 * (vaihe - 0.5).abs() - 1.0;
            final double sini = sin(2 * pi * nuotti.hz * t);
            aalto = (kolmio * 0.45) + (sini * 0.55);
          }
        }

        final int arvo = (aalto * nuotti.voimakkuus * verhokyra * 32767)
            .round()
            .clamp(-32768, 32767);
        naytteet.add(arvo);
      }
    }

    final int dataKoko = naytteet.length * 2;
    final ByteData buffer = ByteData(44 + dataKoko);

    void kirjoitaTeksti(int offset, String teksti) {
      for (int i = 0; i < teksti.length; i++) {
        buffer.setUint8(offset + i, teksti.codeUnitAt(i));
      }
    }

    kirjoitaTeksti(0, 'RIFF');
    buffer.setUint32(4, 36 + dataKoko, Endian.little);
    kirjoitaTeksti(8, 'WAVE');
    kirjoitaTeksti(12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little);
    buffer.setUint16(20, 1, Endian.little);
    buffer.setUint16(22, 1, Endian.little);
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);
    kirjoitaTeksti(36, 'data');
    buffer.setUint32(40, dataKoko, Endian.little);

    for (int i = 0; i < naytteet.length; i++) {
      buffer.setInt16(44 + i * 2, naytteet[i], Endian.little);
    }

    return buffer.buffer.asUint8List();
  }

  void dispose() {
    _soitin.dispose();
  }
}
