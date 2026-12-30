import 'package:url_launcher/url_launcher.dart';

const String webSignInUrl = 'https://teenti.com/sign-in';

/// Where the owner changes the business details. The sign-in page until we know
/// the exact address.
const String webBusinessUrl = webSignInUrl;

/// Where the owner pays for the Teenti package. It always shows the current
/// prices and limits, so the app never has them written in.
const String webBillingUrl = 'https://teenti.com/billing';
const String webTermsUrl = 'https://teenti.com/terms';
const String webPrivacyUrl = 'https://teenti.com/privacy';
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

/// Opens a web page on top of the app (Safari view / Chrome Custom Tab), so
/// the person comes straight back when they close it. Falls back to the
/// phone's browser. Returns false if nothing could open it.
Future<bool> openInApp(String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView)) {
      return true;
    }
  } catch (_) {
    // Not supported on this phone: use the browser.
  }
  return openUrl(url);
}
