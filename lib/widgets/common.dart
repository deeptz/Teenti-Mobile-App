import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../services/app_state.dart';

/// Shows the server's message as it is (the API writes them for people).
String errorText(Object e) =>
    e is ApiException ? e.message : tr('Something went wrong. Please try again.');

void toast(BuildContext context, String message, {SnackBarAction? action}) {
  // The package screen already shows this message in full.
  if (appState.packageBlocked && message == appState.packageMessage) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: action,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        // Otherwise Flutter keeps a message with a button until it is tapped.
        persist: false,
      ),
    );
}

/// Standard bottom sheet presenter for quick choices and edits.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required Widget Function(BuildContext) builder,
  bool isScrollControlled = true,
  bool dismissible = true,
}) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    // Not dismissible: no swipe, no tap outside, so no drag handle either.
    isDismissible: dismissible,
    enableDrag: dismissible,
    showDragHandle: dismissible ? null : false,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(ctx).viewInsets.bottom,
      ),
      child: builder(ctx),
    ),
  );
}

// Small helpers for reading the report-style JSON that is shown as it comes.
double jnum(dynamic v) => v is num ? v.toDouble() : 0;
bool jhas(Map<String, dynamic> m, String key) => m[key] != null;
Map<String, dynamic> jmap(dynamic v) =>
    v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<Map<String, dynamic>> jrows(dynamic v) => v is List
    ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList()
    : <Map<String, dynamic>>[];

class Spinner extends StatelessWidget {
  const Spinner({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

/// Skeleton loader box placeholder for loading states.
class SkeletonLoader extends StatefulWidget {
  const SkeletonLoader({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius = 8,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) {
        final opacity = 0.3 + (_anim.value * 0.4);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: opacity),
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

class SkeletonGrid extends StatelessWidget {
  const SkeletonGrid({super.key, this.itemCount = 8});
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 190,
        mainAxisExtent: 100,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: itemCount,
      itemBuilder: (_, _) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              SkeletonLoader(width: 120, height: 16),
              SkeletonLoader(width: 60, height: 14),
              SkeletonLoader(width: 80, height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Scrolls when the space is short, e.g. with the phone on its side.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 44,
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              tr('Something went wrong'),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              FilledButton.tonalIcon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onRetry!();
                },
                icon: const Icon(Icons.refresh_rounded),
                label: Text(tr('Try again')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView(this.message, {super.key, this.icon = Icons.inbox_outlined});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(color: c),
      ),
    );
  }
}

/// The one main number of a screen. Use it once per screen.
class HeroStat extends StatelessWidget {
  const HeroStat(this.label, this.value, {super.key, this.caption});

  final String label;
  final String value;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = theme.textTheme;
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.titleSmall),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: t.displaySmall?.tabular),
        ),
        if (caption != null) ...[
          const SizedBox(height: 4),
          Text(caption!, style: t.bodySmall?.copyWith(color: muted)),
        ],
      ],
    );
  }
}

/// The thin line between the rows of a list that shares one box. It starts
/// where the text starts, so it doesn't touch the sides.
class RowDivider extends StatelessWidget {
  const RowDivider({super.key});

  @override
  Widget build(BuildContext context) => Divider(
        height: 1,
        thickness: 1,
        indent: 16,
        endIndent: 16,
        color:
            Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.12),
      );

  /// [rows] with a line between them, not above the first or below the last.
  static List<Widget> between(Iterable<Widget> rows) => [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const RowDivider(),
          row,
        ],
      ];
}

/// The day in Tanzania, not in UTC: a sale at 1 am belongs to the new day.
String dayLabel(DateTime date) {
  final now = tzNow();
  final d = toTz(date);
  final diff = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(d.year, d.month, d.day))
      .inDays;
  if (diff == 0) return tr('Today');
  if (diff == 1) return tr('Yesterday');
  return fmtDateWords(date, lang: appState.language);
}

/// A day above its sales or payments, with what they come to.
class DayHeader extends StatelessWidget {
  const DayHeader(this.day, {super.key, this.total});

  final String day;
  final double? total;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(day, style: text.titleMedium)),
          if (total != null)
            Text(money(total!), style: text.titleSmall?.tabular),
        ],
      ),
    );
  }
}

/// The logo of a mobile money network ("mpesa"). A network without one in
/// Assets/networks shows a SIM card instead.
class NetworkLogo extends StatelessWidget {
  const NetworkLogo(this.network, {super.key});
  final String network;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          'Assets/networks/$network.png',
          width: 36,
          height: 36,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => SizedBox.square(
            dimension: 36,
            child: Icon(
              Icons.sim_card_outlined,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.titleMedium
            ?.copyWith(color: theme.colorScheme.onSurface),
      ),
    );
  }
}

/// A row of choice chips used for period / status filters.
class ChipRow<T> extends StatelessWidget {
  const ChipRow({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final o in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(
                  o.$2,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: o.$1 == selected
                        ? Colors.white
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                selected: o.$1 == selected,
                selectedColor: theme.colorScheme.primary,
                backgroundColor: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.5),
                showCheckmark: false,
                side: BorderSide(
                  color: o.$1 == selected
                      ? theme.colorScheme.primary
                      : Colors.grey.shade300,
                ),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  onSelected(o.$1);
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// The card of the receipt on teenti.com: white, with a thin line around it.
class PaperReceiptContainer extends StatelessWidget {
  const PaperReceiptContainer({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF242424) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : const Color(0xFFE8E3DE),
        ),
      ),
      child: child,
    );
  }
}

/// The dashed line between the parts of a receipt.
class DashedLine extends StatelessWidget {
  const DashedLine({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: CustomPaint(
          size: const Size(double.infinity, 1),
          painter: _DashPainter(
            Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
          ),
        ),
      );
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 0.0; x < size.width; x += 5) {
      canvas.drawLine(Offset(x, 0.5),
          Offset((x + 3).clamp(0, size.width).toDouble(), 0.5), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// The official Teenti logo: an arrow rising out of a tent. Drawn as a vector.
class TentArrowPainter extends CustomPainter {
  const TentArrowPainter(this.color);

  final Color color;

  static const double w = 329;
  static const double h = 321;
  static const double aspect = h / w;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / w, size.height / h);

    final path = Path()
      ..moveTo(165, 0)
      ..lineTo(234, 92)
      ..lineTo(188, 92)
      ..lineTo(188, 131)
      ..lineTo(329, 321)
      ..lineTo(209, 321)
      ..lineTo(165, 249)
      ..lineTo(121, 321)
      ..lineTo(0, 321)
      ..lineTo(142, 131)
      ..lineTo(142, 92)
      ..lineTo(96, 92)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(TentArrowPainter old) => old.color != color;
}

class TeentiLogoIcon extends StatelessWidget {
  const TeentiLogoIcon({super.key, this.size = 28, this.color = Colors.white});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size * TentArrowPainter.aspect),
      painter: TentArrowPainter(color),
    );
  }
}

/// The logo for the app bar, as on teenti.com: the orange tent and "teenti" in
/// small letters.
class TeentiLogo extends StatelessWidget {
  const TeentiLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TeentiLogoIcon(size: 30, color: AppTheme.brand),
        SizedBox(width: 10),
        Flexible(
          // Part of the logo, so it keeps its size with large system text.
          child: Text(
            'teenti',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textScaler: TextScaler.noScaling,
          ),
        ),
      ],
    );
  }
}
