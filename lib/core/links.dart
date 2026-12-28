import 'package:url_launcher/url_launcher.dart';

const String webSignInUrl = 'https://teenti.com/sign-in';

/// Where the owner pays for the Teenti package. It always shows the current
/// prices and limits, so the app never has them written in.
const String webBillingUrl = 'https://teenti.com/billing';
const String webSignUpUrl = 'https://teenti.com/sign-up';

/// Opens [url] in the phone's browser (or WhatsApp for wa.me links).
/// Returns false if nothing could open it.
Future<bool> openUrl(String url) async {
  try {
    return await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
