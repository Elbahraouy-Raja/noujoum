import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../config.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets/photo.dart';
import '../../widgets/ui.dart';
import '../client/checkout.dart' show TopBar;
import '../client/room_detail.dart' show amenityIcon;
import '../../widgets/icons.dart';

class RoomEdit extends StatefulWidget {
  const RoomEdit({super.key, this.room, this.houseId});
  final Room? room;
  final String? houseId;
  @override
  State<RoomEdit> createState() => _RoomEditState();
}

class _RoomEditState extends State<RoomEdit> {
  final _form = GlobalKey<FormState>();

  /// Copie de travail : rien n'est modifié avant « Enregistrer ».
  late final Room r = widget.room != null
      ? Room.fromJson(widget.room!.toJson())
      : Room(
          id: context.read.newId(),
          houseId: widget.houseId!,
          name: '',
          description: '',
          type: RoomType.double,
          price: 0,
          capacity: 2,
          surface: 0,
          amenities: {Amenity.wifi},
        );
  late final _name = TextEditingController(text: r.name);
  late final _desc = TextEditingController(text: r.description);
  late final _price = TextEditingController(text: r.price == 0 ? '' : '${r.price}');
  late final _surface = TextEditingController(text: r.surface == 0 ? '' : '${r.surface}');
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _desc, _price, _surface]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _photos() async {
    try {
      final added = await pickPhotos(r.id);
      if (mounted) setState(() => r.photos.addAll(added));
    } catch (_) {
      if (mounted) toast(context, 'Impossible d’ouvrir la galerie. Vérifiez l’accès aux photos.', error: true);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return toast(context, 'Complétez les champs signalés.', error: true);
    setState(() => _busy = true);
    r
      ..name = _name.text.trim()
      ..description = _desc.text.trim()
      ..price = int.parse(_price.text)
      ..surface = int.parse(_surface.text);
    final before = widget.room?.photos ?? const <String>[];
    await context.read.saveRoom(r);
    for (final p in before.where((p) => !r.photos.contains(p))) {
      File(p).delete().ignore();
    }
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, widget.room == null ? '${r.name} est ajoutée.' : '${r.name} est à jour.');
  }

  Future<void> _delete() async {
    if (!await confirm(
      context,
      title: 'Supprimer ${widget.room!.name} ?',
      body: 'La chambre, ses photos et ses avis disparaissent de l’application.',
      yes: 'Supprimer la chambre',
    )) {
      return;
    }
    if (!mounted) return;
    final e = await context.read.deleteRoom(r.id);
    if (!mounted) return;
    if (e != null) return toast(context, e, error: true);
    Navigator.pop(context);
    toast(context, 'Chambre supprimée.');
  }

  String? _num(String v) => (int.tryParse(v) ?? 0) > 0 ? null : 'Entrez un nombre.';

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    return AnnotatedRegion(
      value: overlayOnLight,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              TopBar(widget.room == null ? 'Nouvelle chambre' : 'Modifier ${widget.room!.name}'),
              Expanded(
                child: Form(
                  key: _form,
                  child: SingleChildScrollView(
                    // Pas de liste paresseuse ici : un champ hors écran doit aussi être validé.
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            height: 250,
                            child: AnimatedSwitcher(
                              duration: M.mid,
                              child: SizedBox.expand(key: ValueKey('${r.photos.firstOrNull}'), child: RoomArt(r)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 84,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              Pressable(
                                label: 'Ajouter des photos',
                                onTap: _photos,
                                child: Container(
                                  width: 118,
                                  decoration: BoxDecoration(color: C.accentPale, borderRadius: BorderRadius.circular(16)),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Ico.imagesOutline, color: C.encre),
                                      const SizedBox(height: 4),
                                      Text('Ajouter\ndes photos', textAlign: TextAlign.center, style: T.label.copyWith(height: 1.1)),
                                    ],
                                  ),
                                ),
                              ),
                              for (final p in r.photos)
                                Padding(
                                  padding: const EdgeInsets.only(left: 10),
                                  child: Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: SizedBox(width: 104, height: 84, child: Photo(p)),
                                      ),
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: Pressable(
                                          label: 'Retirer cette photo',
                                          onTap: () => setState(() => r.photos.remove(p)),
                                          child: const Padding(
                                            padding: EdgeInsets.all(8),
                                            child: CircleAvatar(
                                              radius: 13,
                                              backgroundColor: C.encre,
                                              child: Icon(Ico.close, size: 16, color: C.blanc),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Field(controller: _name, label: 'Nom de la chambre', validator: needText, caps: TextCapitalization.sentences),
                        if (s.houses.length > 1) ...[
                          const Text('Maison', style: T.label),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final h in s.houses) ChipBtn(h.name, on: r.houseId == h.id, onTap: () => setState(() => r.houseId = h.id)),
                            ],
                          ),
                          const SizedBox(height: 18),
                        ],
                        const Text('Type', style: T.label),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final t in RoomType.values)
                              ChipBtn(
                                t.label,
                                on: r.type == t,
                                onTap: () => setState(
                                  () => r
                                    ..type = t
                                    ..capacity = t.capacity,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Field(controller: _price, label: 'Prix par nuit', digits: true, suffix: Config.currency, validator: _num),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Field(controller: _surface, label: 'Surface', digits: true, suffix: 'm²', validator: _num),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(child: Text('Jusqu’à ${plural(r.capacity, 'personne')}', style: T.strong)),
                            Stepper2(value: r.capacity, max: 8, label: 'une personne', onChanged: (v) => setState(() => r.capacity = v)),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Field(controller: _desc, label: 'Description', lines: 4, validator: needText, caps: TextCapitalization.sentences),
                        const Text('Dans la chambre', style: T.label),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final a in Amenity.values)
                              () {
                                final on = r.amenities.contains(a);
                                return Pressable(
                                  selected: on,
                                  onTap: () => setState(() => on ? r.amenities.remove(a) : r.amenities.add(a)),
                                  child: AnimatedContainer(
                                    duration: M.fast,
                                    padding: const EdgeInsets.fromLTRB(11, 11, 14, 11),
                                    decoration: BoxDecoration(
                                      color: on ? C.accentPale : C.blanc,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: on ? C.accent : C.ligne, width: 1.5),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(amenityIcon(a), size: 19, color: on ? C.accent : C.gris),
                                        const SizedBox(width: 8),
                                        Text(a.label, style: T.label.copyWith(color: on ? C.accent : C.encre)),
                                      ],
                                    ),
                                  ),
                                );
                              }(),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Btn(widget.room == null ? 'Ajouter la chambre' : 'Enregistrer', busy: _busy, onTap: _save),
                        if (widget.room != null) ...[const SizedBox(height: 10), Btn('Supprimer la chambre', tone: Tone.danger, onTap: _delete)],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
