import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/dasbor_sarpras_screen.dart';
import 'screens/daftar_laporan_screen.dart';
import 'screens/ruang_screen.dart';
import 'screens/status_publik_screen.dart';
import 'lokal.dart';
import 'sesi.dart';
import 'tema.dart';

Future<void> main() async {
  if (hpAndroid) {
    WidgetsFlutterBinding.ensureInitialized();
    folderLokal = await getApplicationSupportDirectory();
    nimSaya = bacaLokal('nim.txt');
    muatAntrean();
    // AC R-08: dicoba tiap 5 detik, jadi terkirim ≤ 10 detik setelah jaringan kembali.
    Timer.periodic(const Duration(seconds: 5), (_) => kirimAntrean());
  }
  // Web publik (R-12) hanya Status Publik; QR pintu membuka ?ruang=<kode>.
  runApp(LaporFasApp(home: kIsWeb ? StatusPublikScreen(ruang: Uri.base.queryParameters['ruang']) : const Beranda()));
}

class LaporFasApp extends StatelessWidget {
  const LaporFasApp({super.key, this.home = const Beranda()});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    final terang = temaLaporFas(Brightness.light), gelap = temaLaporFas(Brightness.dark);
    return MaterialApp(
      title: 'LaporFas',
      theme: terang.toApproximateMaterialTheme(),
      darkTheme: gelap.toApproximateMaterialTheme(),
      localizationsDelegates: FLocalizations.localizationsDelegates,
      supportedLocales: FLocalizations.supportedLocales,
      builder: (context, child) => FTheme(
        data: Theme.brightnessOf(context) == Brightness.light ? terang : gelap,
        child: FToaster(child: child!),
      ),
      home: home,
    );
  }
}

class Beranda extends StatefulWidget {
  const Beranda({super.key});

  @override
  State<Beranda> createState() => _BerandaState();
}

class _BerandaState extends State<Beranda> {
  int _tab = 0;

  // Detail Laporan dan Form Lapor dibuka lewat Navigator.push; enam tujuan terlalu banyak untuk nav bar.
  static const _tujuan = [
    (label: 'Ruang', ikon: FLucideIcons.doorOpen),
    (label: 'Daftar', ikon: FLucideIcons.list),
    (label: 'Sarpras', ikon: FLucideIcons.clipboardList),
    (label: 'Publik', ikon: FLucideIcons.globe),
  ];

  void _pilih(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // IndexedStack menjaga state tiap tab (ruang terpilih, laporan terpilih) saat pindah tab.
        final stack = IndexedStack(
          index: _tab,
          children: const [
            RuangScreen(),
            DaftarLaporanScreen(),
            DasborSarprasScreen(),
            StatusPublikScreen(),
          ],
        );
        if (constraints.maxWidth >= 600) {
          return FScaffold(
            childPad: false,
            sidebar: FSidebar(
              header: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'LaporFas',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: context.theme.colors.primary),
                ),
              ),
              children: [
                for (final (i, t) in _tujuan.indexed)
                  FSidebarItem(
                    icon: Icon(t.ikon),
                    label: Text(t.label),
                    selected: i == _tab,
                    onPress: () => _pilih(i),
                  ),
              ],
            ),
            child: stack,
          );
        }
        return FScaffold(
          childPad: false,
          footer: FBottomNavigationBar(
            index: _tab,
            onChange: _pilih,
            children: [
              for (final t in _tujuan) FBottomNavigationBarItem(icon: Icon(t.ikon), label: Text(t.label)),
            ],
          ),
          child: stack,
        );
      },
    );
  }
}
