import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets/photo.dart';
import '../../widgets/ui.dart';
import '../client/checkout.dart' show TopBar;
import '../../widgets/icons.dart';

class HousesScreen extends StatelessWidget {
  const HousesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    return AnnotatedRegion(
      value: overlayOnLight,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const TopBar('Mes maisons'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  children: [
                    for (final h in s.houses)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Pressable(
                          scale: .98,
                          onTap: () => editHouse(context, h),
                          child: Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: cardBox(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(height: 190, width: double.infinity, child: Photo(s.coverOf(h))),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(h.name, style: T.h2),
                                            Text('${h.city}, ${plural(s.roomsOf(h.id).length, 'chambre')}', style: T.small.copyWith(fontSize: 15)),
                                          ],
                                        ),
                                      ),
                                      const Icon(Ico.createOutline, color: C.accent),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Btn('Ajouter une maison', icon: Ico.add, onTap: () => editHouse(context)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void editHouse(BuildContext context, [House? h]) {
  final s = context.read;
  final form = GlobalKey<FormState>();
  final name = TextEditingController(text: h?.name),
      city = TextEditingController(text: h?.city),
      address = TextEditingController(text: h?.address),
      phone = TextEditingController(text: h?.phone),
      story = TextEditingController(text: h?.story);
  var cover = h?.cover ?? '';
  final choices = <String>{if (cover.isNotEmpty) cover, if (h != null) ...s.roomsOf(h.id).expand((r) => r.photos)}.toList();
  showSheet(
    context,
    title: h == null ? 'Nouvelle maison' : 'Modifier la maison',
    builder: (c) {
      return StatefulBuilder(
        builder: (c, set) => Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Photo de la maison', style: T.label),
              const SizedBox(height: 8),
              SizedBox(
                height: 84,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Pressable(
                      label: 'Choisir une photo dans la galerie',
                      onTap: () async {
                        try {
                          final added = await pickPhotos('maison');
                          if (added.isNotEmpty && c.mounted) {
                            set(() {
                              choices.insertAll(0, added);
                              cover = added.first;
                            });
                          }
                        } catch (_) {
                          if (c.mounted) toast(c, 'Impossible d’ouvrir la galerie.', error: true);
                        }
                      },
                      child: Container(
                        width: 84,
                        decoration: BoxDecoration(color: C.accentPale, borderRadius: BorderRadius.circular(16)),
                        child: const Icon(Ico.imagesOutline, color: C.encre),
                      ),
                    ),
                    for (final p in choices)
                      Pressable(
                        label: 'Utiliser cette photo',
                        selected: p == cover,
                        onTap: () => set(() => cover = p),
                        child: Container(
                          width: 104,
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: p == cover ? C.accent : Colors.transparent, width: 3),
                          ),
                          child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Photo(p)),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Field(controller: name, label: 'Nom de la maison', validator: needText, caps: TextCapitalization.words),
              Field(controller: city, label: 'Ville', validator: needText, caps: TextCapitalization.words),
              Field(controller: address, label: 'Adresse', validator: needText, caps: TextCapitalization.sentences),
              Field(controller: phone, label: 'Téléphone', validator: needPhone, type: TextInputType.phone),
              Field(controller: story, label: 'Présentation', lines: 3, validator: needText, caps: TextCapitalization.sentences),
              Btn(
                h == null ? 'Ajouter la maison' : 'Enregistrer',
                onTap: () async {
                  if (!form.currentState!.validate()) return;
                  await s.saveHouse(
                    House(
                      id: h?.id ?? s.newId(),
                      name: name.text.trim(),
                      city: city.text.trim(),
                      address: address.text.trim(),
                      phone: phone.text.trim(),
                      story: story.text.trim(),
                      cover: cover,
                    ),
                  );
                  if (c.mounted) Navigator.pop(c);
                  if (context.mounted) toast(context, h == null ? 'Maison ajoutée.' : 'Maison mise à jour.');
                },
              ),
              if (h != null) ...[
                const SizedBox(height: 10),
                Btn(
                  'Supprimer la maison',
                  tone: Tone.danger,
                  onTap: () async {
                    if (!await confirm(c, title: 'Supprimer ${h.name} ?', body: 'Elle disparaît de l’application.', yes: 'Supprimer la maison')) {
                      return;
                    }
                    final e = await s.deleteHouse(h.id);
                    if (e != null) return c.mounted ? toast(c, e, error: true) : null;
                    if (c.mounted) Navigator.pop(c);
                    if (context.mounted) toast(context, 'Maison supprimée.');
                  },
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
