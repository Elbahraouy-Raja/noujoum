import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets/ui.dart';
import '../auth.dart';
import '../../widgets/icons.dart';

Future<void> callPhone(BuildContext context, String phone) async {
  final ok = await launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(' ', ''))).catchError((_) => false);
  if (!ok && context.mounted) toast(context, 'Appelez le $phone');
}

/// Cœur des favoris. [onPhoto] : contour blanc, lisible sur une image.
class FavButton extends StatelessWidget {
  const FavButton(this.roomId, {super.key, this.onPhoto = false});
  final String roomId;
  final bool onPhoto;
  @override
  Widget build(BuildContext context) {
    final on = context.store.me?.favorites.contains(roomId) ?? false;
    return Pressable(
      label: on ? 'Retirer des favoris' : 'Ajouter aux favoris',
      scale: .8,
      onTap: () async {
        if (context.read.me == null && !await askLogin(context, 'Connectez-vous pour garder vos chambres préférées.')) return;
        if (context.mounted) await context.read.toggleFavorite(roomId);
      },
      child: SizedBox.square(
        dimension: 48,
        child: AnimatedSwitcher(
          duration: M.mid,
          switchInCurve: M.spring,
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: Stack(
            key: ValueKey(on),
            alignment: Alignment.center,
            children: [
              Icon(
                Ico.heart,
                size: 27,
                color: on
                    ? C.rouge
                    : onPhoto
                    ? const Color(0x80000000)
                    : Colors.transparent,
              ),
              if (onPhoto || !on) Icon(Ico.heartOutline, size: 29, color: onPhoto ? C.blanc : C.encre),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ligne de chambre : photo à gauche, texte à droite.
class RoomRow extends StatelessWidget {
  const RoomRow(this.room, {super.key, this.onTap, this.trailing, this.subtitle, this.tag});
  final Room room;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? subtitle, tag;
  @override
  Widget build(BuildContext context) {
    final art = SizedBox.square(
      dimension: 92,
      child: tag == null
          ? RoomThumb(room, w: 92, h: 92)
          : PhotoHero(tag: tag!, path: room.photos.firstOrNull ?? '', radius: 12, child: RoomArt(room)),
    );
    return Pressable(
      onTap: onTap,
      scale: .98,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            art,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(room.name, style: T.h3),
                  const SizedBox(height: 3),
                  Text(subtitle ?? '${room.type.label}, ${context.store.house(room.houseId)?.name ?? ''}', style: T.small),
                  const SizedBox(height: 5),
                  Text('${money(room.price)} la nuit', style: T.label.copyWith(fontSize: 15)),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
