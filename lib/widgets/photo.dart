import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../theme.dart';
import 'icons.dart';

/// Photo livrée avec l'application (`assets/...`) ou ajoutée par l'administrateur.
class Photo extends StatelessWidget {
  const Photo(this.path, {super.key, this.alignment = Alignment.center, this.fit = BoxFit.cover});
  final String path;
  final Alignment alignment;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    const none = ColoredBox(
      color: C.nappe,
      child: Center(child: Icon(Ico.cameraOutline, color: C.gris)),
    );
    final asset = path.startsWith('assets/');
    if (path.isEmpty || (!asset && kIsWeb)) return none;
    return Image(
      image: asset ? AssetImage(path) : ResizeImage(FileImage(File(path)), width: 1600, allowUpscaling: false) as ImageProvider,
      fit: fit,
      alignment: alignment,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      frameBuilder: (_, child, frame, sync) => sync ? child : AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: M.mid, child: child),
      errorBuilder: (_, _, _) => none,
    );
  }
}

/// Choisit des photos dans la galerie et les copie dans l'application.
Future<List<String>> pickPhotos(String prefix) async {
  final picked = await ImagePicker().pickMultiImage(maxWidth: 1800, imageQuality: 85);
  if (picked.isEmpty) return [];
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/chambres');
  await dir.create(recursive: true);
  final added = <String>[];
  for (final (i, x) in picked.indexed) {
    final path = '${dir.path}/$prefix-${DateTime.now().microsecondsSinceEpoch}-$i.jpg';
    await x.saveTo(path);
    added.add(path);
  }
  return added;
}
