import 'package:flutter/material.dart';

class PesanGalat extends StatelessWidget {
  const PesanGalat(this.pesan, {super.key, required this.onCobaLagi});

  final String pesan;
  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(pesan),
          const SizedBox(height: 12),
          FilledButton(onPressed: onCobaLagi, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}
