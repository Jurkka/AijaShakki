import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';

class RetroAanet {
  bool mykistetty = true;
  final AudioPlayer _soitin = AudioPlayer();

  Future<void> _soitaTaajuudet(
    List<({double hz, int ms, double voimakkuus})> nuotit,
  ) async {
    if (mykistetty) return;
    try {
      final wavData = _luoWav(nuotit);
      await _soitin.stop();
      await _soitin.play(BytesSource(wavData));
    } catch (_) {}
  }

  void soitaPelaajaSiirto() {
    _soitaTaajuudet([
      (hz: 440.00, ms: 55, voimakkuus: 0.16),
      (hz: 587.33, ms: 75, voimakkuus: 0.16),
    ]);
  }

  void soitaAijaSiirto() {
    _soitaTaajuudet([
      (hz: 329.63, ms: 60, voimakkuus: 0.16),
      (hz: 261.63, ms: 85, voimakkuus: 0.16),
    ]);
  }

  void soitaEraVoitto() {
    _soitaTaajuudet([
      (hz: 440.00, ms: 90, voimakkuus: 0.18),
      (hz: 554.37, ms: 90, voimakkuus: 0.18),
      (hz: 659.25, ms: 90, voimakkuus: 0.18),
      (hz: 880.00, ms: 230, voimakkuus: 0.20),
    ]);
  }

  void soitaOtteluVoitto() {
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
    _soitaTaajuudet([
      (hz: 349.23, ms: 130, voimakkuus: 0.17),
      (hz: 329.63, ms: 130, voimakkuus: 0.17),
      (hz: 293.66, ms: 130, voimakkuus: 0.17),
      (hz: 220.00, ms: 280, voimakkuus: 0.17),
    ]);
  }

  void soitaNappi() {
    _soitaTaajuudet([
      (hz: 523.25, ms: 45, voimakkuus: 0.13),
    ]);
  }

  void soitaVaroitusPiippaus() {
    _soitaTaajuudet([
      (hz: 659.25, ms: 45, voimakkuus: 0.11),
    ]);
  }

  Uint8List _luoWav(
    List<({double hz, int ms, double voimakkuus})> nuotit,
  ) {
    const int sampleRate = 22050;
    final List<int> naytteet = [];

    for (final nuotti in nuotit) {
      final int maara = (sampleRate * nuotti.ms / 1000).round();
      final int nousuMaara = min(180, (maara * 0.18).round());
      final int laskuMaara = min(400, (maara * 0.45).round());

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
          final double vaihe = (nuotti.hz * t) % 1.0;
          final double kolmio = 4.0 * (vaihe - 0.5).abs() - 1.0;
          final double sini = sin(2 * pi * nuotti.hz * t);
          aalto = (kolmio * 0.45) + (sini * 0.55);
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
