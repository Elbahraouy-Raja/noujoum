import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'admin/requests.dart';
import 'client/bookings.dart';
import 'client/checkout.dart';

class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key});
  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  Set<String>? _fresh;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_fresh != null) return;
    final s = context.read;
    _fresh = {
      for (final n in s.myNotices)
        if (!n.read) n.id,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) => s.markNoticesRead());
  }

  @override
  Widget build(BuildContext context) {
    final s = context.store, l = s.myNotices;
    return AnnotatedRegion(
      value: overlayOnLight,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const TopBar('Notifications'),
              Expanded(
                child: l.isEmpty
                    ? const Center(
                        child: Empty(title: 'Tout est calme', body: 'Les réponses et les changements de séjour s’afficheront ici.'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                        itemCount: l.length,
                        itemBuilder: (_, i) {
                          final n = l[i], fresh = _fresh!.contains(n.id);
                          final b = s.bookings.where((b) => b.id == n.bookingId).firstOrNull;
                          return Rise(
                            order: i,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Pressable(
                                scale: .98,
                                onTap: b == null
                                    ? null
                                    : () => s.isAdmin
                                          ? openAdminBooking(context, b.id)
                                          : Navigator.push(context, MaterialPageRoute(builder: (_) => BookingDetail(b.id))),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: fresh ? C.accentPale : C.blanc,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: fresh ? C.accentPale : C.ligne),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 5),
                                        child: Dot(color: fresh ? C.accent : C.ligne),
                                      ),
                                      const SizedBox(width: 13),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(n.title, style: T.strong),
                                            const SizedBox(height: 3),
                                            Text(n.body, style: T.body.copyWith(fontSize: 15)),
                                            const SizedBox(height: 5),
                                            Text(cap(ago(n.date, s.now())), style: T.small),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
