import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

// Semantics, bukan FButton.selected: state selected mencerahkan primary sampai kontras 4.38.
Widget pilihan(String teks, {required bool terpilih, required VoidCallback? onPress}) => Semantics(
      selected: terpilih,
      child: FButton(
        mainAxisSize: MainAxisSize.min,
        variant: terpilih ? FButtonVariant.primary : FButtonVariant.secondary,
        onPress: onPress,
        child: Text(teks),
      ),
    );
