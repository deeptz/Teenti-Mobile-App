import '../models/models.dart';
import 'format.dart';
import 'i18n.dart';

/// The WhatsApp message with what to order, in the language of the app.
/// A very long list is cut off, and says so: a link can't hold all of it.
String buildReorderList(
  List<Product> products, {
  String? shopName,
  int limit = 100,
}) {
  final left = products.length - limit;
  return [
    [
      tr('To order'),
      if ((shopName ?? '').isNotEmpty) titleCase(shopName!),
    ].join(' - '),
    '',
    for (final p in products.take(limit))
      [
        p.outOfStock
            ? '• ${p.name}: ${tr('finished')}'
            : '• ${p.name}: ${trf('{n} left', {
                    'n': '${qtyText(p.stock)} ${p.unit}'
                  })}',
        if (p.reorderLevel > 0)
          trf('reorder at {n}', {'n': qtyText(p.reorderLevel)}),
      ].join(', '),
    if (left > 0) trf('and {n} more', {'n': left}),
  ].join('\n');
}
