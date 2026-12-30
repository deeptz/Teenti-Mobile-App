import '../services/app_state.dart';

/// Lightweight, comprehensive English / Kiswahili translation helper.
class Tr {
  static final Map<String, Map<String, String>> _dict = {
    // Navigation & Shell
    'Till': {'en': 'Till', 'sw': 'Mauzo'},
    'Dashboard': {'en': 'Dashboard', 'sw': 'Dashibodi'},
    'Sales': {'en': 'Sales', 'sw': 'Kumbukumbu'},
    'Stock': {'en': 'Stock', 'sw': 'Akiba'},
    'Products & stock': {'en': 'Products & stock', 'sw': 'Bidhaa na Akiba'},
    'Collections': {'en': 'Collections', 'sw': 'Makusanyo'},
    'Customers': {'en': 'Customers', 'sw': 'Wateja'},
    'My day': {'en': 'My day', 'sw': 'Siku Yangu'},
    'Settings': {'en': 'Settings', 'sw': 'Mipangilio'},
    'More Options': {'en': 'More Options', 'sw': 'Machaguo Zaidi'},
    'More': {'en': 'More', 'sw': 'Zaidi'},

    // Settings
    'App Preferences': {'en': 'App Preferences', 'sw': 'Mapendeleo ya Programu'},
    'App Theme': {'en': 'App Theme', 'sw': 'Mandhari ya Programu'},
    'Language': {'en': 'Language', 'sw': 'Lugha ya Programu'},
    'Light': {'en': 'Light', 'sw': 'Nuru'},
    'Dark': {'en': 'Dark', 'sw': 'Giza'},
    'English': {'en': 'English', 'sw': 'Kiingereza'},
    'Kiswahili': {'en': 'Kiswahili', 'sw': 'Kiswahili'},
    'Change password': {'en': 'Change password', 'sw': 'Badilisha Nenosiri'},
    'Sign out': {'en': 'Sign out', 'sw': 'Toka kwenye Akaunti'},
    'Sign out?': {'en': 'Sign out?', 'sw': 'Utoke kwenye akaunti?'},
    'You will need your email and password to sign in again.': {
      'en': 'You will need your email and password to sign in again.',
      'sw': 'Utahitaji barua pepe na nenosiri lako kuingia tena.',
    },
    'The items in the cart will be removed.': {
      'en': 'The items in the cart will be removed.',
      'sw': 'Bidhaa zilizo kwenye kikapu zitaondolewa.',
    },

    'My account': {'en': 'My account', 'sw': 'Akaunti Yangu'},

    // Sign-up
    'Create account': {
      'en': 'Create account',
      'sw': 'Fungua akaunti',
    },
    'Sign in': {
      'en': 'Sign in',
      'sw': 'Ingia',
    },
    'Forgot password?': {
      'en': 'Forgot password?',
      'sw': 'Umesahau nenosiri?',
    },
    'Email': {
      'en': 'Email',
      'sw': 'Barua pepe',
    },
    'Your business': {
      'en': 'Your business',
      'sw': 'Biashara yako',
    },
    'Business name': {
      'en': 'Business name',
      'sw': 'Jina la biashara',
    },
    'Your name': {
      'en': 'Your name',
      'sw': 'Jina lako',
    },
    'Password': {
      'en': 'Password',
      'sw': 'Nenosiri',
    },
    'Use at least 8 characters': {
      'en': 'Use at least 8 characters',
      'sw': 'Tumia herufi 8 au zaidi',
    },
    'Enter a valid email': {
      'en': 'Enter a valid email',
      'sw': 'Weka barua pepe sahihi',
    },
    'Fill this in': {
      'en': 'Fill this in',
      'sw': 'Jaza hapa',
    },
    'Check the fields marked in red.': {
      'en': 'Check the fields marked in red.',
      'sw': 'Angalia sehemu zenye rangi nyekundu.',
    },
    'First shop (optional)': {
      'en': 'First shop (optional)',
      'sw': 'Duka la kwanza (si lazima)',
    },
    'Choose a package': {
      'en': 'Choose a package',
      'sw': 'Chagua kifurushi',
    },
    'Choose a package.': {
      'en': 'Choose a package.',
      'sw': 'Chagua kifurushi.',
    },
    'per month': {
      'en': 'per month',
      'sw': 'kwa mwezi',
    },
    'For business owners. Staff don\'t sign up: the owner adds them.': {
      'en': 'For business owners. Staff don\'t sign up: the owner adds them.',
      'sw': 'Kwa wamiliki wa biashara. Wafanyakazi hawajisajili: mmiliki ndiye anawaongeza.',
    },
    'There is no free trial: you pay for the package before you start. You can still choose another one when you pay.': {
      'en': 'There is no free trial: you pay for the package before you start. You can still choose another one when you pay.',
      'sw': 'Hakuna majaribio ya bure: unalipia kifurushi kabla ya kuanza. Bado unaweza kuchagua kingine unapolipa.',
    },
    'I accept the Terms and Conditions and the Privacy Policy': {
      'en': 'I accept the Terms and Conditions and the Privacy Policy',
      'sw': 'Ninakubali Vigezo na Masharti na Sera ya Faragha',
    },
    'Accept the Terms and Privacy Policy to continue.': {
      'en': 'Accept the Terms and Privacy Policy to continue.',
      'sw': 'Kubali Masharti na Sera ya Faragha ili uendelee.',
    },
    'Read the Terms': {
      'en': 'Read the Terms',
      'sw': 'Soma Masharti',
    },
    'Read the Privacy Policy': {
      'en': 'Read the Privacy Policy',
      'sw': 'Soma Sera ya Faragha',
    },
    'Only need the Payment APIs? Sign up on teenti.com': {
      'en': 'Only need the Payment APIs? Sign up on teenti.com',
      'sw': 'Unahitaji Payment APIs pekee? Jisajili teenti.com',
    },
    'Create your business on the Teenti page. Then open the confirmation link in your email, and sign in here.': {
      'en': 'Create your business on the Teenti page. Then open the confirmation link in your email, and sign in here.',
      'sw': 'Fungua biashara yako kwenye ukurasa wa Teenti. Kisha fungua kiungo cha uthibitisho kwenye barua pepe yako, na uingie hapa.',
    },
    'Open the sign-up page': {
      'en': 'Open the sign-up page',
      'sw': 'Fungua ukurasa wa kujisajili',
    },
    'Back to sign in': {
      'en': 'Back to sign in',
      'sw': 'Rudi kuingia',
    },
    'Check your email': {
      'en': 'Check your email',
      'sw': 'Angalia barua pepe yako',
    },
    'I\'ve confirmed my email': {
      'en': 'I\'ve confirmed my email',
      'sw': 'Nimethibitisha barua pepe',
    },
    'Send the link again': {
      'en': 'Send the link again',
      'sw': 'Tuma kiungo tena',
    },
    'Wrong email?': {
      'en': 'Wrong email?',
      'sw': 'Barua pepe si sahihi?',
    },

    // Teenti package
    'Teenti package': {'en': 'Teenti package', 'sw': 'Kifurushi cha Teenti'},
    'Pay now': {'en': 'Pay now', 'sw': 'Lipa sasa'},
    'Later': {'en': 'Later', 'sw': 'Baadaye'},
    'Try again': {'en': 'Try again', 'sw': 'Jaribu tena'},
    'View packages and prices': {
      'en': 'View packages and prices',
      'sw': 'Tazama vifurushi na bei'
    },
    'Opens teenti.com': {
      'en': 'Opens teenti.com',
      'sw': 'Inafungua teenti.com'
    },
    'No package chosen': {
      'en': 'No package chosen',
      'sw': 'Hakuna kifurushi kilichochaguliwa'
    },
    'Active': {'en': 'Active', 'sw': 'Kinatumika'},
    'Free month': {'en': 'Free month', 'sw': 'Mwezi wa bure'},
    'Overdue': {'en': 'Overdue', 'sw': 'Kimechelewa'},
    'Ended': {'en': 'Ended', 'sw': 'Kimeisha'},
    'Not paid': {'en': 'Not paid', 'sw': 'Hakijalipiwa'},
    'Your package has ended': {
      'en': 'Your package has ended',
      'sw': 'Kifurushi chako kimeisha'
    },
    'Package not paid': {
      'en': 'Package not paid',
      'sw': 'Kifurushi hakijalipiwa'
    },
    'Nothing has been deleted. Everything opens again as soon as the package is paid.':
        {
      'en':
          'Nothing has been deleted. Everything opens again as soon as the package is paid.',
      'sw':
          'Hakuna kilichofutwa. Kila kitu kitafunguka tena mara kifurushi kikilipiwa.'
    },
    'The package is still not paid.': {
      'en': 'The package is still not paid.',
      'sw': 'Kifurushi bado hakijalipiwa.'
    },
    'Open Collections': {'en': 'Open Collections', 'sw': 'Fungua Makusanyo'},
    'Could not open the browser. Go to teenti.com.': {
      'en': 'Could not open the browser. Go to teenti.com.',
      'sw': 'Imeshindwa kufungua kivinjari. Nenda teenti.com.'
    },

    // Shops
    'Shops & Locations': {'en': 'Shops & Locations', 'sw': 'Maduka na Maeneo'},
    'Shops & Multi-Shop Tracking': {
      'en': 'Shops & Multi-Shop Tracking',
      'sw': 'Maduka na Ufuatiliaji wa Maduka'
    },
    'Subscription': {'en': 'Subscription', 'sw': 'Kifurushi'},
    'Shops': {'en': 'Shops', 'sw': 'Maduka'},
    'Add Shop Branch': {'en': 'Add Shop Branch', 'sw': 'Ongeza Duka Jipya'},
    'Active Shop': {'en': 'Active Shop', 'sw': 'Duka la Sasa'},

    // Till & POS
    'Search name or SKU': {'en': 'Search name or SKU', 'sw': 'Tafuta jina au SKU'},
    'Search name or SKU to add items': {
      'en': 'Search name or SKU to add items',
      'sw': 'Tafuta jina au SKU kuongeza bidhaa'
    },
    'Selected Items': {'en': 'Selected Items', 'sw': 'Bidhaa Zilizochaguliwa'},
    'Complete sale': {'en': 'Complete sale', 'sw': 'Kamilisha mauzo'},
    'Payment': {'en': 'Payment', 'sw': 'Malipo'},
    'Total amount': {'en': 'Total amount', 'sw': 'Jumla ya malipo'},
    'Confirm payment': {'en': 'Confirm payment', 'sw': 'Thibitisha malipo'},
    'Send payment request': {
      'en': 'Send payment request',
      'sw': 'Tuma ombi la malipo',
    },
    'Add More Items': {'en': 'Add More Items', 'sw': 'Ongeza Bidhaa Zaidi'},
    'Out of stock': {'en': 'Out of stock', 'sw': 'Imekwisha akibani'},
    'Low': {'en': 'Low', 'sw': 'Pungufu'},

    // Charge Screen
    'Charge': {'en': 'Charge', 'sw': 'Kamilisha Malipo'},
    'Payment method': {'en': 'Payment method', 'sw': 'Njia ya Malipo'},
    'Cash': {'en': 'Cash', 'sw': 'Fedha Taslimu'},
    'Mobile Money': {'en': 'Mobile Money', 'sw': 'Pesa ya Simu'},
    'Card': {'en': 'Card', 'sw': 'Kadi'},
    'Customer & Note (optional)': {
      'en': 'Customer & Note (optional)',
      'sw': 'Mteja na Maelezo (si lazima)'
    },

    // Receipt
    'VAT Receipt': {'en': 'VAT Receipt', 'sw': 'Risiti ya VAT'},
    'Receipt': {'en': 'Receipt', 'sw': 'Risiti ya Mauzo'},
    'Print': {'en': 'Print', 'sw': 'Chapa Risiti'},
    'WhatsApp': {'en': 'WhatsApp', 'sw': 'Tuma WhatsApp'},
    'Void this sale': {'en': 'Void this sale', 'sw': 'Batilisha Mauzo Haya'},

    // Common Buttons & Messages
    'Save': {'en': 'Save', 'sw': 'Hifadhi'},
    'Cancel': {'en': 'Cancel', 'sw': 'Ghairi'},
    'Current password': {'en': 'Current password', 'sw': 'Nenosiri la sasa'},
    'New password': {'en': 'New password', 'sw': 'Nenosiri jipya'},
    'At least 8 characters': {
      'en': 'At least 8 characters',
      'sw': 'Angalau herufi 8',
    },
    'Repeat new password': {'en': 'Repeat new password', 'sw': 'Rudia nenosiri jipya'},
  };

  static String text(String key, String lang) {
    if (lang == 'sw' && _dict.containsKey(key)) {
      return _dict[key]!['sw'] ?? key;
    }
    return _dict[key]?['en'] ?? key;
  }
}

/// Global translation helper function.
String tr(String key) => Tr.text(key, appState.language);
