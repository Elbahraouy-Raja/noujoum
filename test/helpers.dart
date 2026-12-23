import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> loadFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(File(f).readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await l.load();
  }

  await load('Fraunces', ['assets/fonts/Fraunces_400Regular.ttf', 'assets/fonts/Fraunces_600SemiBold.ttf']);
  await load('DMSans', [
    for (final w in ['400Regular', '500Medium', '600SemiBold', '700Bold']) 'assets/fonts/DMSans_$w.ttf',
  ]);
  await load('Ionicons', ['assets/fonts/Ionicons.ttf']);
}
