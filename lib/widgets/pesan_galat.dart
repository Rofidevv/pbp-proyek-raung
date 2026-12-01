import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

class PesanGalat extends StatelessWidget {
  const PesanGalat(this.pesan, {super.key, required this.onCobaLagi});

  final String pesan;
  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(FLucideIcons.triangleAlert, size: 32, color: context.theme.colors.mutedForeground),
            const SizedBox(height: 12),
            Text(pesan, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FButton(mainAxisSize: MainAxisSize.min, onPress: onCobaLagi, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
