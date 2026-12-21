import 'dart:math';
import 'package:flutter/material.dart';
import 'suurennuslasi.dart';

class PelilautaWidget extends StatefulWidget {
  final List<List<String>> lauta;
  final List<Point<int>> voittorivi;
  final List<Point<int>> uhkaRivi;
  final bool onkoVakavaUhka;
  final Point<int>? viimeisinSiirto;
  final bool estetty;
  final bool automaattiZoomPaalla;
  final VoidCallback? onVaihdaAutomaattiZoom;
  final void Function(int rivi, int sarake) onValitseRuutu;
  final VoidCallback onZoomNappiPainettu;
  final VoidCallback? onZoomMuuttui;

  const PelilautaWidget({
    super.key,
    required this.lauta,
    required this.voittorivi,
    required this.uhkaRivi,
    required this.onkoVakavaUhka,
    required this.viimeisinSiirto,
    required this.estetty,
    this.automaattiZoomPaalla = true,
    this.onVaihdaAutomaattiZoom,
    required this.onValitseRuutu,
    required this.onZoomNappiPainettu,
    this.onZoomMuuttui,
  });

  @override
  State<PelilautaWidget> createState() => PelilautaWidgetState();
}

class PelilautaWidgetState extends State<PelilautaWidget> {
  final TransformationController _zoomController = TransformationController();
  double _nykyinenZoom = 1.0;
  double _viimeisinLautaKoko = 340.0;
  Point<int>? _esikatseluRuutu;
  Offset? _sormiPaikkaLaudalla;

  int get _koko => widget.lauta.length;

  @override
  void initState() {
    super.initState();
    _zoomController.addListener(_paivitaZoomTila);
  }

  @override
  void didUpdateWidget(covariant PelilautaWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.automaattiZoomPaalla &&
        (widget.viimeisinSiirto != oldWidget.viimeisinSiirto ||
            !oldWidget.automaattiZoomPaalla)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sovitaNakymaMerkkeihin();
      });
    } else if (!widget.automaattiZoomPaalla && oldWidget.automaattiZoomPaalla) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) nollaaNakyma();
      });
    }
  }

  @override
  void dispose() {
    _zoomController.removeListener(_paivitaZoomTila);
    _zoomController.dispose();
    super.dispose();
  }

  void nollaaNakyma() {
    _zoomController.value = Matrix4.identity();
    setState(() {
      _esikatseluRuutu = null;
      _sormiPaikkaLaudalla = null;
    });
    widget.onZoomMuuttui?.call();
  }

  void _paivitaZoomTila() {
    final skaala = _zoomController.value.getMaxScaleOnAxis();
    if ((skaala - _nykyinenZoom).abs() > 0.02) {
      setState(() => _nykyinenZoom = skaala);
      widget.onZoomMuuttui?.call();
    }
  }

  void _muutaZoomia(double muutos) {
    widget.onZoomNappiPainettu();
    final nykyinen = _zoomController.value.getMaxScaleOnAxis();
    final uusi = (nykyinen + muutos).clamp(1.0, 2.5);
    if ((uusi - nykyinen).abs() >= 0.01) {
      _keskitaMerkkeihin(uusi);
    }
  }

  void _sovitaNakymaMerkkeihin() {
    int minR = _koko;
    int maxR = -1;
    int minS = _koko;
    int maxS = -1;

    for (int r = 0; _koko > r; r++) {
      for (int s = 0; _koko > s; s++) {
        if (widget.lauta[r][s] != '') {
          if (minR > r) minR = r;
          if (r > maxR) maxR = r;
          if (minS > s) minS = s;
          if (s > maxS) maxS = s;
        }
      }
    }

    if (0 > maxR) {
      nollaaNakyma();
      return;
    }

    final int korkeusRuutuina = (maxR - minR + 1) + 4;
    final int leveysRuutuina = (maxS - minS + 1) + 4;
    final int tarvittavaAlue = max(korkeusRuutuina, leveysRuutuina);
    final double sopivaSkaala = (_koko / tarvittavaAlue).clamp(1.0, 2.2);

    _keskitaMerkkeihin(sopivaSkaala);
  }

  void _keskitaMerkkeihin(double skaala) {
    if (1.02 >= skaala) {
      _zoomController.value = Matrix4.identity();
      return;
    }

    int minR = _koko;
    int maxR = -1;
    int minS = _koko;
    int maxS = -1;

    for (int r = 0; _koko > r; r++) {
      for (int s = 0; _koko > s; s++) {
        if (widget.lauta[r][s] != '') {
          if (minR > r) minR = r;
          if (r > maxR) maxR = r;
          if (minS > s) minS = s;
          if (s > maxS) maxS = s;
        }
      }
    }

    final double keskiRivi = maxR >= 0 ? (minR + maxR) / 2.0 : (_koko - 1) / 2.0;
    final double keskiSarake =
        maxS >= 0 ? (minS + maxS) / 2.0 : (_koko - 1) / 2.0;

    final double sisusKoko = _viimeisinLautaKoko - 12.0;
    final double ruutuKoko = sisusKoko / _koko;

    final double kohdeX = 6.0 + (keskiSarake + 0.5) * ruutuKoko;
    final double kohdeY = 6.0 + (keskiRivi + 0.5) * ruutuKoko;
    final double ruudunKeskus = _viimeisinLautaKoko / 2.0;

    final double minSiirto = _viimeisinLautaKoko * (1.0 - skaala);
    final double dx = (ruudunKeskus - kohdeX * skaala).clamp(minSiirto, 0.0);
    final double dy = (ruudunKeskus - kohdeY * skaala).clamp(minSiirto, 0.0);

    _zoomController.value = Matrix4.identity()
      ..translate(dx, dy)
      ..scale(skaala);
  }
  Point<int>? _laskeRuutu(Offset paikallinen, double lautaKoko) {
    final kaanteinen = Matrix4.tryInvert(_zoomController.value);
    final sisainen = kaanteinen != null
        ? MatrixUtils.transformPoint(kaanteinen, paikallinen)
        : paikallinen;

    final sisusKoko = lautaKoko - 12.0;
    final dx = sisainen.dx - 6.0;
    final dy = sisainen.dy - 6.0;

    if (0 > dx || 0 > dy || dx >= sisusKoko || dy >= sisusKoko) return null;

    final ruutuKoko = sisusKoko / _koko;
    final sarake = (dx / ruutuKoko).floor().clamp(0, _koko - 1);
    final rivi = (dy / ruutuKoko).floor().clamp(0, _koko - 1);
    return Point(rivi, sarake);
  }

  void _paivitaKosketus(Offset paikallinen, double lautaKoko) {
    if (widget.estetty) return;
    setState(() {
      _sormiPaikkaLaudalla = paikallinen;
      _esikatseluRuutu = _laskeRuutu(paikallinen, lautaKoko);
    });
  }

  void _vapautaKosketus() {
    final valittu = _esikatseluRuutu;
    setState(() {
      _sormiPaikkaLaudalla = null;
      _esikatseluRuutu = null;
    });
    if (valittu != null && !widget.estetty) {
      widget.onValitseRuutu(valittu.x, valittu.y);
    }
  }

  void _peruutaKosketus() {
    setState(() {
      _sormiPaikkaLaudalla = null;
      _esikatseluRuutu = null;
    });
  }

  Widget zoomOhjaimet() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.onVaihdaAutomaattiZoom != null)
            Tooltip(
              message: widget.automaattiZoomPaalla
                  ? 'Automaattizoom päällä (napauta sammuttaaksesi)'
                  : 'Automaattizoom pois päältä (napauta käynnistääksesi)',
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  widget.onZoomNappiPainettu();
                  widget.onVaihdaAutomaattiZoom!();
                },
                child: Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: widget.automaattiZoomPaalla
                        ? Colors.indigo
                        : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'Auto',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: widget.automaattiZoomPaalla
                          ? Colors.white
                          : Colors.black54,
                    ),
                  ),
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.zoom_out, size: 20),
            tooltip: 'Loitonna',
            onPressed: _nykyinenZoom > 1.02 ? () => _muutaZoomia(-0.4) : null,
          ),
          GestureDetector(
            onTap: _nykyinenZoom > 1.02
                ? () {
                    widget.onZoomNappiPainettu();
                    nollaaNakyma();
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                '${(_nykyinenZoom * 100).round()}%',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.indigo,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.zoom_in, size: 20),
            tooltip: 'Lähennä',
            onPressed: 2.48 > _nykyinenZoom ? () => _muutaZoomia(0.4) : null,
          ),
        ],
      ),
    );
  }
  Widget _rakennaRuutu(int rivi, int sarake) {
    final arvo = widget.lauta[rivi][sarake];
    final piste = Point(rivi, sarake);

    final onVoitto = widget.voittorivi.contains(piste);
    final onViimeisin = widget.viimeisinSiirto == piste;
    final onUhka = widget.uhkaRivi.contains(piste);
    final onEsikatselu = _esikatseluRuutu == piste && arvo == '';

    final Color taustaVari = onVoitto
        ? Colors.green.shade200
        : onUhka
            ? (widget.onkoVakavaUhka
                ? Colors.red.shade100
                : Colors.orange.shade100)
            : onEsikatselu
                ? Colors.indigo.shade100
                : onViimeisin
                    ? Colors.amber.shade100
                    : const Color(0xFFEEF1F6);

    final Border? reunus = onVoitto
        ? Border.all(color: Colors.green.shade700, width: 1.5)
        : onUhka
            ? Border.all(
                color: widget.onkoVakavaUhka
                    ? Colors.red.shade700
                    : Colors.orange.shade700,
                width: 1.5,
              )
            : onEsikatselu
                ? Border.all(color: Colors.indigo, width: 1.4)
                : null;

    return Container(
      decoration: BoxDecoration(
        color: taustaVari,
        borderRadius: BorderRadius.circular(4),
        border: reunus,
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.contain,
        child: Padding(
          padding: const EdgeInsets.all(2.0),
          child: Text(
            arvo.isNotEmpty ? arvo : (onEsikatselu ? 'X' : ''),
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: arvo == 'X'
                  ? Colors.indigo
                  : arvo == 'O'
                      ? Colors.pink.shade600
                      : Colors.indigo.withValues(alpha: 0.45),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool suurennuslasiAktiivinen = _sormiPaikkaLaudalla != null &&
        _esikatseluRuutu != null &&
        !widget.estetty;

    return SizedBox(
      width: double.infinity,
      child: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final lautaKoko = constraints.maxWidth;
            _viimeisinLautaKoko = lautaKoko;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Listener(
                    onPointerDown: (e) =>
                        _paivitaKosketus(e.localPosition, lautaKoko),
                    onPointerMove: (e) =>
                        _paivitaKosketus(e.localPosition, lautaKoko),
                    onPointerUp: (_) => _vapautaKosketus(),
                    onPointerCancel: (_) => _peruutaKosketus(),
                    child: InteractiveViewer(
                      transformationController: _zoomController,
                      minScale: 1.0,
                      maxScale: 2.5,
                      panEnabled:
                          !suurennuslasiAktiivinen && _nykyinenZoom > 1.02,
                      scaleEnabled: !suurennuslasiAktiivinen,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.indigo.shade100.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.indigo.shade400,
                            width: 3.0,
                          ),
                        ),
                        padding: const EdgeInsets.all(2.0),
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: _koko,
                            crossAxisSpacing: 2,
                            mainAxisSpacing: 2,
                          ),
                          itemCount: _koko * _koko,
                          itemBuilder: (context, indeksi) {
                            return _rakennaRuutu(
                                indeksi ~/ _koko, indeksi % _koko);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                if (suurennuslasiAktiivinen)
                  SuurennuslasiWidget(
                    lauta: widget.lauta,
                    keskus: _esikatseluRuutu!,
                    sormi: _sormiPaikkaLaudalla!,
                    lautaKoko: lautaKoko,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
