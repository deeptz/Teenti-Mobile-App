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
    'System': {'en': 'System', 'sw': 'Mfumo wa Simu'},
    'English': {'en': 'English', 'sw': 'Kiingereza'},
    'Kiswahili': {'en': 'Kiswahili', 'sw': 'Kiswahili'},
    'Security & Administration': {
      'en': 'Security & Administration',
      'sw': 'Usalama na Utawala'
    },
    'Change password': {'en': 'Change password', 'sw': 'Badilisha Nenosiri'},
    'Sign out': {'en': 'Sign out', 'sw': 'Toka kwenye Akaunti'},

    // Shops
    'Shops & Locations': {'en': 'Shops & Locations', 'sw': 'Maduka na Maeneo'},
    'Shops & Multi-Shop Tracking': {
      'en': 'Shops & Multi-Shop Tracking',
      'sw': 'Maduka na Ufuatiliaji wa Maduka'
    },
    'Add Shop Branch': {'en': 'Add Shop Branch', 'sw': 'Ongeza Duka Jipya'},
    'Active Shop': {'en': 'Active Shop', 'sw': 'Duka la Sasa'},
    'Shop Name': {'en': 'Shop Name', 'sw': 'Jina la Duka'},
    'Location (optional)': {
      'en': 'Location (optional)',
      'sw': 'Eneo la Duka (mfn. Kariakoo)'
    },

    // Till & POS
    'Search name or SKU': {'en': 'Search name or SKU', 'sw': 'Tafuta jina au SKU'},
    'Search name or SKU to add items': {
      'en': 'Search name or SKU to add items',
      'sw': 'Tafuta jina au SKU kuongeza bidhaa'
    },
    'Selected Items': {'en': 'Selected Items', 'sw': 'Bidhaa Zilizochaguliwa'},
    'Browse Catalog': {'en': 'Browse Catalog', 'sw': 'Tazama Bidhaa Zote'},
    'Complete Sale': {'en': 'Complete Sale', 'sw': 'Kamilisha Mauzo'},
    'Clear': {'en': 'Clear', 'sw': 'Futa Cart'},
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
    'New password (at least 8 characters)': {
      'en': 'New password (at least 8 characters)',
      'sw': 'Nenosiri jipya (tarakimu 8+)'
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
