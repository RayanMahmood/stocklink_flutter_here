import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../models/market_order.dart';

CollectionReference<Map<String, dynamic>> get _ratings =>
    FirebaseFirestore.instance.collection('order_ratings');

class OrderRatingActions extends StatelessWidget {
  const OrderRatingActions({super.key, required this.order, required this.uid});

  final MarketOrder order;
  final String uid;

  @override
  Widget build(BuildContext context) {
    if (!order.isDelivered) return const SizedBox.shrink();
    final targets = [
      if (order.buyerId == uid) ...[
        (kind: 'seller', id: order.sellerId, label: 'Seller'),
        if (order.fulfillment == 'delivery')
          (kind: 'transporter', id: order.transporterId, label: 'Transporter'),
      ],
      if (order.sellerId == uid)
        (kind: 'buyer', id: order.buyerId, label: 'Buyer'),
    ].where((target) => target.id.isNotEmpty && target.id != uid);
    return Wrap(
      spacing: 8,
      children: [
        for (final target in targets)
          _RatingButton(
            key: ValueKey((order.id, target.kind, uid)),
            orderId: order.id,
            kind: target.kind,
            recipientId: target.id,
            reviewerId: uid,
            label: target.label,
          ),
      ],
    );
  }
}

class _RatingButton extends StatefulWidget {
  const _RatingButton({
    super.key,
    required this.orderId,
    required this.kind,
    required this.recipientId,
    required this.reviewerId,
    required this.label,
  });

  final String orderId;
  final String kind;
  final String recipientId;
  final String reviewerId;
  final String label;

  @override
  State<_RatingButton> createState() => _RatingButtonState();
}

class _RatingButtonState extends State<_RatingButton> {
  late final _document = _ratings.doc('${widget.orderId}_${widget.kind}');
  late final _rating = _document.snapshots();
  bool _busy = false;

  Future<void> _rate() async {
    setState(() => _busy = true);
    try {
      final stars = await showDialog<int>(
        context: context,
        builder: (dialog) => SimpleDialog(
          title: Text('Rate the ${widget.label.toLowerCase()}'),
          children: [
            for (var value = 5; value >= 1; value--)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialog, value),
                child: Text(value == 1 ? '1 star' : '$value stars'),
              ),
          ],
        ),
      );
      if (stars == null || !mounted) return;
      await _document.set({
        'orderId': widget.orderId,
        'kind': widget.kind,
        'recipientId': widget.recipientId,
        'reviewerId': widget.reviewerId,
        'stars': stars,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) _message('Rating submitted.');
    } catch (_) {
      if (mounted) _message('Could not submit the rating.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _rating,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Text('${widget.label} rating unavailable');
          }
          final stars = snapshot.data?.data()?['stars'];
          return OutlinedButton.icon(
            onPressed:
                _busy || !snapshot.hasData || stars != null ? null : _rate,
            icon: Icon(stars == null ? Icons.star_outline : Icons.star),
            label: Text(stars == null
                ? 'Rate ${widget.label.toLowerCase()}'
                : '${widget.label} rated $stars / 5'),
          );
        },
      );
}

class ReceivedRatings extends StatefulWidget {
  const ReceivedRatings({super.key, required this.uid});

  final String uid;

  @override
  State<ReceivedRatings> createState() => _ReceivedRatingsState();
}

class _ReceivedRatingsState extends State<ReceivedRatings> {
  late final _received =
      _ratings.where('recipientId', isEqualTo: widget.uid).snapshots();

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _received,
        builder: (context, snapshot) {
          final ratings = snapshot.data?.docs ?? [];
          final total = ratings.fold<int>(
              0, (total, rating) => total + (rating.data()['stars'] as int));
          final summary = snapshot.hasError
              ? 'Could not load ratings.'
              : !snapshot.hasData
                  ? 'Loading ratings...'
                  : ratings.isEmpty
                      ? 'No ratings yet'
                      : '${(total / ratings.length).toStringAsFixed(1)} / 5 from '
                          '${ratings.length} ${ratings.length == 1 ? 'rating' : 'ratings'}';
          return Card(
            child: ListTile(
              leading: const Icon(Icons.star_outline),
              title: const Text('Ratings received'),
              subtitle: Text(summary),
            ),
          );
        },
      );
}
