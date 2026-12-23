import 'package:material_ui/material_ui.dart';

import '../../data/store.dart';
import '../../theme.dart';
import '../../widgets/ui.dart';
import '../auth.dart';
import 'room_card.dart';
import 'room_detail.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key, required this.onExplore});
  final VoidCallback onExplore;
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final favs = [for (final id in s.me?.favorites ?? const <String>[]) ?s.room(id)];
    return AnnotatedRegion(
      value: overlayOnLight,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 0, 4, 16),
              child: Text('Vos favoris', style: T.h1),
            ),
            if (favs.isEmpty)
              Empty(
                title: 'Rien de côté pour l’instant',
                body: 'Touchez le cœur d’une chambre pour la retrouver ici.',
                action: s.me == null ? 'Se connecter' : 'Voir les chambres',
                onTap: s.me == null ? () => askLogin(context, 'Connectez-vous pour garder vos chambres préférées.') : onExplore,
              )
            else
              for (final (i, r) in favs.indexed)
                Padding(
                  key: ValueKey(r.id),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Rise(
                    order: i,
                    child: RoomRow(r, tag: 'fav-${r.id}', trailing: FavButton(r.id), onTap: () => openRoom(context, r, 'fav-${r.id}')),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
