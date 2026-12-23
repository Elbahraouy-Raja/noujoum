import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets/ui.dart';
import 'houses.dart';
import 'room_edit.dart';
import '../../widgets/icons.dart';

class RoomsScreen extends StatelessWidget {
  const RoomsScreen({super.key});

  void _open(BuildContext context, [Room? r, String? houseId]) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => RoomEdit(room: r, houseId: houseId),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    var i = 0;
    return AnnotatedRegion(
      value: overlayOnLight,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            Row(
              children: [
                const SizedBox(width: 4),
                const Expanded(child: Text('Chambres', style: T.h1)),
                if (s.houses.isNotEmpty)
                  Btn('Ajouter', dense: true, expand: false, icon: Ico.add, onTap: () => _open(context, null, s.houses.first.id)),
              ],
            ),
            if (s.houses.isEmpty)
              Empty(
                title: 'Commencez par une maison',
                body: 'Donnez son nom et son adresse, puis ajoutez ses chambres.',
                action: 'Ajouter une maison',
                onTap: () => editHouse(context),
              ),
            for (final h in s.houses) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 26, 0, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(h.name, style: T.h2),
                    Text('${h.city}, ${plural(s.roomsOf(h.id).length, 'chambre')}', style: T.small.copyWith(fontSize: 15)),
                  ],
                ),
              ),
              for (final r in s.roomsOf(h.id))
                Padding(
                  key: ValueKey(r.id),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Rise(
                    order: i++,
                    child: Pressable(
                      scale: .98,
                      onTap: () => _open(context, r),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: cardBox(),
                        child: Row(
                          children: [
                            AnimatedOpacity(opacity: r.open ? 1 : .4, duration: M.mid, child: RoomThumb(r, w: 78, h: 78)),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.name, style: T.h3),
                                  const SizedBox(height: 3),
                                  Text('${r.type.label}, ${plural(r.capacity, 'personne')}', style: T.small),
                                  const SizedBox(height: 4),
                                  Text('${money(r.price)} la nuit', style: T.label.copyWith(fontSize: 15)),
                                ],
                              ),
                            ),
                            Column(
                              children: [
                                Switch(
                                  value: r.open,
                                  activeThumbColor: C.blanc,
                                  activeTrackColor: C.accent,
                                  onChanged: (v) {
                                    r.open = v;
                                    s.saveRoom(r);
                                    final n = s.upcomingFor(r.id).length;
                                    toast(
                                      context,
                                      v
                                          ? '${r.name} est ouverte à la réservation.'
                                          : n == 0
                                          ? '${r.name} est fermée.'
                                          : '${r.name} est fermée. ${plural(n, 'séjour prévu reste valable', 'séjours prévus restent valables')}.',
                                    );
                                  },
                                ),
                                Text(r.open ? 'Ouverte' : 'Fermée', style: T.small.copyWith(fontSize: 13)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Btn('Ajouter une chambre à ${h.name}', dense: true, tone: Tone.light, icon: Ico.add, onTap: () => _open(context, null, h.id)),
            ],
          ],
        ),
      ),
    );
  }
}
