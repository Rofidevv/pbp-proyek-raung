import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../api.dart';
import '../models.dart';
import '../widgets/pesan_galat.dart';
import '../widgets/pilihan.dart';

const _webPublik = 'https://rofidevv.github.io/pbp-proyek-raung/';

/// Isi QR pintu (R-13): halaman web publik ruang itu (R-12).
String urlRuang(String kode) => Uri.parse(_webPublik).replace(queryParameters: {'ruang': kode}).toString();

/// Satu halaman A4 per ruang: kode ruang dan QR ke halaman web publiknya.
pw.Document dokumenQr(List<Ruang> ruang) {
  final doc = pw.Document();
  for (final r in ruang) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Center(
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text(r.kode, style: pw.TextStyle(fontSize: 72, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 24),
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: urlRuang(r.kode),
                width: 320,
                height: 320,
                drawText: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
  return doc;
}

// Diganti di widget test; di desktop membuka dialog cetak Windows.
Future<void> Function(pw.Document) cetakPdf =
    (doc) => Printing.layoutPdf(name: 'QR pintu LaporFas', onLayout: (_) => doc.save());

class RekapGedungScreen extends StatefulWidget {
  const RekapGedungScreen({super.key});

  @override
  State<RekapGedungScreen> createState() => _RekapGedungScreenState();
}

class _RekapGedungScreenState extends State<RekapGedungScreen> {
  List<Ruang>? _ruang;
  List<Laporan> _laporan = [];
  String? _galat;
  StatusLaporan? _status; // null = semua yang belum Ditutup
  final _terpilih = <String>{};

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final ruang = await ambilRuang();
      // Kontrak R-13: GET /ruang/{kode}/laporan per ruang.
      final laporan = await Future.wait([for (final r in ruang) ambilLaporanRuang(r.kode)]);
      if (!mounted) return;
      setState(() {
        _ruang = ruang;
        _laporan = [for (final l in laporan) ...l];
      });
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGalat(e));
    }
  }

  bool _cocok(Laporan l) => _status == null ? l.status != StatusLaporan.ditutup : l.status == _status;

  void _centang(Iterable<String> kode, bool nilai) =>
      setState(() => nilai ? _terpilih.addAll(kode) : _terpilih.removeAll(kode));

  Future<void> _cetak() async {
    final ruang = [for (final r in _ruang!) if (_terpilih.contains(r.kode)) r];
    if (ruang.isEmpty) {
      showFToast(context: context, title: const Text('Pilih ruang atau gedung terlebih dahulu'));
      return;
    }
    try {
      await cetakPdf(dokumenQr(ruang));
    } catch (_) {
      if (mounted) showFToast(context: context, title: const Text('Dialog cetak tidak bisa dibuka.'));
    }
  }

  Widget _kartu(String gedung, List<Ruang> ruang, double lebar) {
    final kode = [for (final r in ruang) r.kode];
    final jumlah = _laporan.where((l) => kode.contains(l.ruang) && _cocok(l)).length;
    return SizedBox(
      width: lebar,
      child: FCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FCheckbox(
                label: Text('$gedung · $jumlah laporan'),
                value: _terpilih.containsAll(kode),
                onChange: (v) => _centang(kode, v),
              ),
              for (final r in ruang)
                Padding(
                  padding: const EdgeInsets.only(left: 24, top: 8),
                  child: FCheckbox(
                    label: Text(r.kode),
                    value: _terpilih.contains(r.kode),
                    onChange: (v) => _centang([r.kode], v),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _isi() {
    final ruang = _ruang;
    if (_galat != null) return PesanGalat(_galat!, onCobaLagi: _muat);
    if (ruang == null) return const Center(child: FCircularProgress());
    final gedung = {for (final r in ruang) r.gedung}.toList()..sort();
    return ListView(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            pilihan('Semua terbuka', terpilih: _status == null, onPress: () => setState(() => _status = null)),
            // Ditutup bukan laporan terbuka, jadi tidak jadi filter.
            for (final s in const [StatusLaporan.menunggu, StatusLaporan.diproses, StatusLaporan.selesai])
              pilihan(s.label, terpilih: _status == s, onPress: () => setState(() => _status = s)),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final kolom = (constraints.maxWidth / 296).floor().clamp(1, 4);
            final w = (constraints.maxWidth - 16 * (kolom - 1)) / kolom;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [for (final g in gedung) _kartu(g, [for (final r in ruang) if (r.gedung == g) r], w)],
            );
          },
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: FButton(mainAxisSize: MainAxisSize.min, onPress: _cetak, child: const Text('Cetak QR')),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return FScaffold(
      header: FHeader.nested(
        title: const Text('Rekap per gedung'),
        prefixes: [FHeaderAction.back(semanticsLabel: 'Kembali', onPress: () => Navigator.pop(context))],
      ),
      child: _isi(),
    );
  }
}
