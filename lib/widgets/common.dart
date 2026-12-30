import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../services/app_state.dart';

/// Shows the server's message as it is (the API writes them for people).
String errorText(Object e) =>
    e is ApiException ? e.message : 'Something went wrong. Please try again.';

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
              'Something went wrong',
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
                label: const Text('Try again'),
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

/// Two columns of [StatTile]s. The height follows the text size, so the values
/// fit on narrow phones and with large system text.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisExtent: 40 + MediaQuery.textScalerOf(context).scale(46),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
        ),
        children: children,
      );
}

/// A label with a big value, used on dashboards.
class StatTile extends StatelessWidget {
  const StatTile(this.label, this.value, {super.key, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: t.titleLarge?.tabular.copyWith(color: color),
              ),
            ),
          ],
        ),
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

/// Container that styles content like a paper receipt with torn edges.
class PaperReceiptContainer extends StatelessWidget {
  const PaperReceiptContainer({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF242424) : const Color(0xFFFFFDF9);
    final borderColor = isDark ? Colors.grey.shade800 : const Color(0xFFE5DFD3);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CustomPaint(
          foregroundPainter: _TornEdgePainter(color: borderColor),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _TornEdgePainter extends CustomPainter {
  const _TornEdgePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final path = Path()..moveTo(0, size.height);
    const toothWidth = 10.0;
    const toothHeight = 4.0;
    final count = (size.width / toothWidth).ceil();

    for (var i = 0; i < count; i++) {
      final x = i * toothWidth;
      path.lineTo(x + toothWidth / 2, size.height - toothHeight);
      path.lineTo(x + toothWidth, size.height);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _TornEdgePainter oldDelegate) =>
      oldDelegate.color != color;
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
