import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/links.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import 'common.dart';

/// Opens a teenti.com page in the browser, or says so when it can't.
Future<void> openWebPage(BuildContext context, String url) async {
  HapticFeedback.selectionClick();
  final ok = await openUrl(url);
  if (!ok && context.mounted) {
    toast(context, tr('Could not open the browser. Go to teenti.com.'));
  }
}

/// The warning for the owner, or null when there is nothing to warn about.
String? packageWarning(TeentiPackage p, DateTime now, {String lang = 'en'}) {
  if (!p.needsWarning(now)) return null;
  final sw = lang == 'sw';
  final ends = fmtDateWords(p.endsAt!, lang: lang);
  if (p.isFree) {
    return sw
        ? 'Teenti ni bure kwako hadi $ends. Chagua kifurushi na ulipe kabla ya hapo ili uendelee kutumia Run my business.'
        : 'Teenti is free for you until $ends. Choose a package and pay before then to keep using Run my business.';
  }
  if (p.isGrace) {
    final until = p.accessUntil;
    if (until == null) {
      return sw
          ? 'Kifurushi chako kilipaswa kulipiwa $ends.'
          : 'Your package was due on $ends.';
    }
    final last = fmtDateWords(until, lang: lang);
    return sw
        ? 'Kifurushi chako kilipaswa kulipiwa $ends. Lipia kabla ya $last.'
        : 'Your package was due on $ends. Renew before $last.';
  }
  return sw
      ? 'Kifurushi chako kinapaswa kulipiwa $ends.'
      : 'Your package is due on $ends.';
}

/// A small bar for the owner before access stops. Staff can't pay, so they
/// never see it.
class PackageBar extends StatelessWidget {
  const PackageBar({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final me = appState.me;
        final package = me?.package;
        if (me == null || package == null || !me.user.isOwner) {
          return const SizedBox.shrink();
        }
        final text =
            packageWarning(package, DateTime.now(), lang: appState.language);
        if (text == null) return const SizedBox.shrink();

        final scheme = Theme.of(context).colorScheme;
        final late = package.isGrace;
        final fg = late ? scheme.onErrorContainer : scheme.onPrimaryContainer;
        return Material(
          color: late ? scheme.errorContainer : scheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 4),
            child: Row(
              children: [
                Icon(Icons.event_rounded, size: 20, color: fg),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(text, style: TextStyle(fontSize: 13, color: fg)),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: fg),
                  onPressed: () => openWebPage(context, webBillingUrl),
                  child: Text(tr('Pay now')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The pop-up shown to the owner once after sign-in (free month or overdue).
Future<void> showPackagePopup(BuildContext context, String message) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tr('Teenti package')),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(tr('Later')),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(ctx);
            openWebPage(context, webBillingUrl);
          },
          child: Text(tr('Pay now')),
        ),
      ],
    ),
  );
}

/// The package's name, status and dates (for the owner). Prices and limits can
/// change, so they are only on the website.
class PackageCard extends StatelessWidget {
  const PackageCard(this.package, {super.key});

  final TeentiPackage package;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = package;
    final (label, color) = switch (p.status) {
      'free' => ('Free month', Colors.blue.shade700),
      'grace' => ('Overdue', Colors.orange.shade800),
      'ended' => ('Ended', scheme.error),
      'unpaid' => ('Not paid', scheme.error),
      _ => ('Active', Colors.green.shade700),
    };
    final sw = appState.language == 'sw';
    final ends = p.endsAt;
    String? dates;
    if (ends != null) {
      final past = p.isGrace || p.isEnded;
      final day = fmtDateWords(ends, lang: appState.language);
      dates = sw
          ? '${past ? 'Kiliisha' : 'Kinaisha'} $day'
          : '${past ? 'Ended' : 'Ends'} $day';
      final until = p.accessUntil;
      if (p.isGrace && until != null) {
        final last = fmtDateWords(until, lang: appState.language);
        dates += sw ? '\nProgramu inafanya kazi hadi $last'
            : '\nThe app works until $last';
      }
    }

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.workspace_premium_rounded, color: scheme.primary),
            title: Text(
              p.name ?? tr('No package chosen'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: dates == null ? null : Text(dates),
            trailing: Pill(tr(label), color: color),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.sell_outlined),
            title: Text(tr('View packages and prices')),
            subtitle: Text(tr('Opens teenti.com')),
            trailing: const Icon(Icons.launch_rounded, size: 18),
            onTap: () => openWebPage(context, webBillingUrl),
          ),
        ],
      ),
    );
  }
}
