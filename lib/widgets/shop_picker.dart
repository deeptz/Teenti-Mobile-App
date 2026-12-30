import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../models/models.dart';

/// Filters a page by shop; null is all shops. The list opens below the field,
/// unlike DropdownButton, which puts it over the field.
class ShopPicker extends StatelessWidget {
  const ShopPicker({
    super.key,
    required this.shops,
    required this.selected,
    required this.onSelected,
  });

  final List<Shop> shops;
  final int? selected;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final options = <(int?, String)>[
      (null, tr('All shops')),
      for (final s in shops) (s.id, titleCase(s.name)),
    ];
    final current = options.firstWhere((o) => o.$1 == selected,
        orElse: () => options.first);

    return LayoutBuilder(
      builder: (context, box) => MenuAnchor(
        style: MenuStyle(
          minimumSize: WidgetStatePropertyAll(Size(box.maxWidth, 0)),
          // A long list scrolls instead of moving up over the field.
          maximumSize: WidgetStatePropertyAll(Size(box.maxWidth, 300)),
        ),
        menuChildren: [
          for (final o in options)
            MenuItemButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                if (o.$1 != selected) onSelected(o.$1);
              },
              trailingIcon: o.$1 == current.$1
                  ? Icon(Icons.check_rounded, size: 20, color: scheme.primary)
                  : null,
              child: Text(o.$2, style: theme.textTheme.bodyMedium),
            ),
        ],
        builder: (context, menu, _) => InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => menu.isOpen ? menu.close() : menu.open(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Icon(Icons.store_mall_directory_rounded,
                    size: 20, color: scheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    current.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                Icon(Icons.keyboard_arrow_down_rounded,
                    color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
