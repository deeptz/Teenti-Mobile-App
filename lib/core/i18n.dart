import '../services/app_state.dart';

/// Lightweight, comprehensive English / Kiswahili translation helper.
class Tr {
  static final Map<String, Map<String, String>> _dict = {
    // Navigation & Shell
    'Till': {'en': 'Till', 'sw': 'Mauzo'},
    'Dashboard': {'en': 'Dashboard', 'sw': 'Dashibodi'},
    'Sales': {'en': 'Sales', 'sw': 'Rekodi'},
    'Stock': {'en': 'Stock', 'sw': 'Stoo'},
    'Products & stock': {'en': 'Products & stock', 'sw': 'Bidhaa na Stoo'},
    'Collections': {'en': 'Collections', 'sw': 'Makusanyo'},
    'Customers': {'en': 'Customers', 'sw': 'Wateja'},
    'My day': {'en': 'My day', 'sw': 'Siku Yangu'},
    'Profile': {'en': 'Profile', 'sw': 'Wasifu'},
    'VAT-registered': {'en': 'VAT-registered', 'sw': 'Imesajiliwa VAT'},
    'Not VAT-registered': {
      'en': 'Not VAT-registered',
      'sw': 'Haijasajiliwa VAT',
    },
    'Business': {'en': 'Business', 'sw': 'Biashara'},
    'Mobile money balance and payments': {
      'en': 'Mobile money balance and payments',
      'sw': 'Salio na malipo ya simu',
    },
    'Contacts, purchases and total spent': {
      'en': 'Contacts, purchases and total spent',
      'sw': 'Mawasiliano, manunuzi na jumla ya matumizi',
    },

    // Settings
    'App Preferences': {'en': 'App Preferences', 'sw': 'Mapendeleo ya Programu'},
    'App Theme': {'en': 'App Theme', 'sw': 'Mandhari ya Programu'},
    'Light': {'en': 'Light', 'sw': 'Nuru'},
    'Dark': {'en': 'Dark', 'sw': 'Giza'},
    'Language': {'en': 'Language', 'sw': 'Lugha ya Programu'},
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

    // Business details
    'Add your TIN': {
      'en': 'Add your TIN',
      'sw': 'Weka TIN yako',
    },
    'Your receipts show no TIN': {
      'en': 'Your receipts show no TIN',
      'sw': 'Risiti zako hazina TIN',
    },
    'Business details': {
      'en': 'Business details',
      'sw': 'Taarifa za biashara',
    },
    'Contacts': {
      'en': 'Contacts',
      'sw': 'Mawasiliano',
    },
    'Address': {
      'en': 'Address',
      'sw': 'Anwani',
    },
    'Tax and receipts': {
      'en': 'Tax and receipts',
      'sw': 'Kodi na risiti',
    },
    'VAT': {
      'en': 'VAT',
      'sw': 'VAT',
    },
    'Prices include VAT': {
      'en': 'Prices include VAT',
      'sw': 'Bei zinajumuisha VAT',
    },
    'VAT is added to the prices': {
      'en': 'VAT is added to the prices',
      'sw': 'VAT inaongezwa kwenye bei',
    },
    'Receipt footer': {
      'en': 'Receipt footer',
      'sw': 'Maneno ya mwisho wa risiti',
    },
    'Edit business details': {
      'en': 'Edit business details',
      'sw': 'Badilisha taarifa za biashara',
    },

    // My details
    'My details': {
      'en': 'My details',
      'sw': 'Taarifa zangu',
    },
    'Name': {
      'en': 'Name',
      'sw': 'Jina',
    },
    'Phone number': {
      'en': 'Phone number',
      'sw': 'Namba ya simu',
    },
    'Not added': {
      'en': 'Not added',
      'sw': 'Haijawekwa',
    },
    'Change email': {
      'en': 'Change email',
      'sw': 'Badilisha barua pepe',
    },
    'Change phone number': {
      'en': 'Change phone number',
      'sw': 'Badilisha namba ya simu',
    },
    'New email': {
      'en': 'New email',
      'sw': 'Barua pepe mpya',
    },
    'New phone number': {
      'en': 'New phone number',
      'sw': 'Namba mpya ya simu',
    },
    'We will send a code to this address.': {
      'en': 'We will send a code to this address.',
      'sw': 'Tutatuma namba ya uthibitisho kwenye barua pepe hii.',
    },
    'We will send a code to your email.': {
      'en': 'We will send a code to your email.',
      'sw': 'Tutatuma namba ya uthibitisho kwenye barua pepe yako.',
    },
    'Send code': {
      'en': 'Send code',
      'sw': 'Tuma namba',
    },
    'Enter the code': {
      'en': 'Enter the code',
      'sw': 'Weka namba',
    },
    'We sent a 6-digit code to': {
      'en': 'We sent a 6-digit code to',
      'sw': 'Tumetuma namba ya tarakimu 6 kwenda',
    },
    'Code': {
      'en': 'Code',
      'sw': 'Namba ya uthibitisho',
    },
    'Confirm': {
      'en': 'Confirm',
      'sw': 'Thibitisha',
    },
    'Send a new code': {
      'en': 'Send a new code',
      'sw': 'Tuma namba mpya',
    },
    'Send a new code in': {
      'en': 'Send a new code in',
      'sw': 'Tuma namba mpya baada ya',
    },
    'We sent a new code.': {
      'en': 'We sent a new code.',
      'sw': 'Tumetuma namba mpya.',
    },
    'Enter your current password.': {
      'en': 'Enter your current password.',
      'sw': 'Weka nenosiri lako la sasa.',
    },
    'The new password needs at least 8 characters.': {
      'en': 'The new password needs at least 8 characters.',
      'sw': 'Nenosiri jipya linahitaji angalau herufi 8.',
    },
    'The new passwords do not match.': {
      'en': 'The new passwords do not match.',
      'sw': 'Manenosiri mapya hayafanani.',
    },
    'Enter a valid email address.': {
      'en': 'Enter a valid email address.',
      'sw': 'Weka barua pepe sahihi.',
    },
    'This is already your email.': {
      'en': 'This is already your email.',
      'sw': 'Hii tayari ni barua pepe yako.',
    },
    'Enter a valid phone number.': {
      'en': 'Enter a valid phone number.',
      'sw': 'Weka namba sahihi ya simu.',
    },
    'Password changed.': {
      'en': 'Password changed.',
      'sw': 'Nenosiri limebadilishwa.',
    },
    'Email changed.': {
      'en': 'Email changed.',
      'sw': 'Barua pepe imebadilishwa.',
    },
    'Phone number changed.': {
      'en': 'Phone number changed.',
      'sw': 'Namba ya simu imebadilishwa.',
    },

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
    'Shop branch': {'en': 'Shop branch', 'sw': 'Tawi la duka'},
    'Add Shop Branch': {'en': 'Add Shop Branch', 'sw': 'Ongeza Duka Jipya'},
    'Active Shop': {'en': 'Active Shop', 'sw': 'Duka la Sasa'},

    // Till & POS
    'Search name or SKU': {'en': 'Search name or SKU', 'sw': 'Tafuta jina au SKU'},
    'Search name or SKU to add items': {
      'en': 'Search name or SKU to add items',
      'sw': 'Tafuta jina au SKU kuongeza bidhaa'
    },
    'Cart': {'en': 'Cart', 'sw': 'Kikapu'},
    'Products': {'en': 'Products', 'sw': 'Bidhaa'},
    'Complete sale': {'en': 'Complete sale', 'sw': 'Kamilisha mauzo'},
    'Payment': {'en': 'Payment', 'sw': 'Malipo'},
    'Total amount': {'en': 'Total amount', 'sw': 'Jumla ya malipo'},
    'Confirm payment': {'en': 'Confirm payment', 'sw': 'Thibitisha malipo'},
    'Send payment request': {
      'en': 'Send payment request',
      'sw': 'Tuma ombi la malipo',
    },
    'Out of stock': {'en': 'Out of stock', 'sw': 'Imekwisha stoo'},
    'Low': {'en': 'Low', 'sw': 'Pungufu'},
    'Out': {'en': 'Out', 'sw': 'Haipo'},
    'All': {'en': 'All', 'sw': 'Zote'},
    'In stock': {'en': 'In stock', 'sw': 'Zipo'},

    // Charge Screen
    'Charge': {'en': 'Charge', 'sw': 'Kamilisha Malipo'},
    'Payment method': {'en': 'Payment method', 'sw': 'Njia ya Malipo'},
    'Cash': {'en': 'Cash', 'sw': 'Fedha Taslimu'},
    'Mobile Money': {'en': 'Mobile Money', 'sw': 'Pesa ya Simu'},
    'Card': {'en': 'Card', 'sw': 'Kadi'},
    'Customer name': {'en': 'Customer name', 'sw': 'Jina la mteja'},
    'Customer phone': {'en': 'Customer phone', 'sw': 'Simu ya mteja'},
    'Customer TIN (9 digits)': {
      'en': 'Customer TIN (9 digits)',
      'sw': 'TIN ya mteja (tarakimu 9)',
    },
    'Note': {'en': 'Note', 'sw': 'Maelezo'},
    'With a phone number the customer is saved.': {
      'en': 'With a phone number the customer is saved.',
      'sw': 'Ukiweka namba ya simu, mteja anahifadhiwa.',
    },
    'The customer TIN must have 9 digits.': {
      'en': 'The customer TIN must have 9 digits.',
      'sw': 'TIN ya mteja lazima iwe na tarakimu 9.',
    },
    'Returning customer': {'en': 'Returning customer', 'sw': 'Mteja wa zamani'},
    '1 purchase': {'en': '1 purchase', 'sw': 'Manunuzi 1'},
    '{n} purchases': {'en': '{n} purchases', 'sw': 'Manunuzi {n}'},
    'last {date}': {'en': 'last {date}', 'sw': 'mwisho {date}'},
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

    // Collections
    'Received': {'en': 'Received', 'sw': 'Imepokelewa'},
    'Waiting': {'en': 'Waiting', 'sw': 'Inasubiri'},
    'Failed': {'en': 'Failed', 'sw': 'Imeshindikana'},
    'Cancelled': {'en': 'Cancelled', 'sw': 'Imeghairiwa'},
    '1 payment': {'en': '1 payment', 'sw': 'Malipo 1'},
    '{n} payments': {'en': '{n} payments', 'sw': 'Malipo {n}'},
    'you receive {amount}': {
      'en': 'you receive {amount}',
      'sw': 'unapokea {amount}',
    },
    'No payments found.': {
      'en': 'No payments found.',
      'sw': 'Hakuna malipo yaliyopatikana.',
    },
    'No payments yet.': {'en': 'No payments yet.', 'sw': 'Hakuna malipo bado.'},
    'Balance': {'en': 'Balance', 'sw': 'Salio'},
    'Collected {amount} · Fees {fees}': {
      'en': 'Collected {amount} · Fees {fees}',
      'sw': 'Zilizokusanywa {amount} · Ada {fees}',
    },
    'Today, after fees': {'en': 'Today, after fees', 'sw': 'Leo, baada ya ada'},
    'This month, after fees': {
      'en': 'This month, after fees',
      'sw': 'Mwezi huu, baada ya ada',
    },
    'Waiting for customers': {
      'en': 'Waiting for customers',
      'sw': 'Inasubiri wateja',
    },
    'Phone, reference or receipt': {
      'en': 'Phone, reference or receipt',
      'sw': 'Simu, kumbukumbu au risiti',
    },
    'Filter': {'en': 'Filter', 'sw': 'Chuja'},
    'All payments': {'en': 'All payments', 'sw': 'Malipo yote'},
    'From anywhere': {'en': 'From anywhere', 'sw': 'Kutoka popote'},
    'From the till': {'en': 'From the till', 'sw': 'Kutoka kwenye mauzo'},
    'From other systems': {
      'en': 'From other systems',
      'sw': 'Kutoka mifumo mingine',
    },
    'Fee': {'en': 'Fee', 'sw': 'Ada'},
    'You receive': {'en': 'You receive', 'sw': 'Unapokea'},
    'Network': {'en': 'Network', 'sw': 'Mtandao'},
    'Reference': {'en': 'Reference', 'sw': 'Kumbukumbu'},
    'Date': {'en': 'Date', 'sw': 'Tarehe'},

    // Totals of the cart
    'Subtotal before VAT': {
      'en': 'Subtotal before VAT',
      'sw': 'Jumla kabla ya VAT',
    },
    'Total': {'en': 'Total', 'sw': 'Jumla'},

    // Dashboard, sales and stock
    'Send this list on WhatsApp': {
      'en': 'Send this list on WhatsApp',
      'sw': 'Tuma orodha hii kwa WhatsApp',
    },
    'Could not open WhatsApp.': {
      'en': 'Could not open WhatsApp.',
      'sw': 'Imeshindikana kufungua WhatsApp.',
    },
    'To order': {'en': 'To order', 'sw': 'Bidhaa za kuagiza'},
    'finished': {'en': 'finished', 'sw': 'imeisha'},
    '{n} left': {'en': '{n} left', 'sw': 'zimebaki {n}'},
    'reorder at {n}': {'en': 'reorder at {n}', 'sw': 'agiza ikifika {n}'},
    'and {n} more': {'en': 'and {n} more', 'sw': 'na nyingine {n}'},
    'Add product': {'en': 'Add product', 'sw': 'Ongeza bidhaa'},
    'Show archived': {'en': 'Show archived', 'sw': 'Onyesha zilizofichwa'},
    'No products yet.': {
      'en': 'No products yet.',
      'sw': 'Hakuna bidhaa bado.',
    },
    'No products found.': {
      'en': 'No products found.',
      'sw': 'Hakuna bidhaa zilizopatikana.',
    },
    'Archived': {'en': 'Archived', 'sw': 'Imefichwa'},
    'This product will be hidden from the till catalog.': {
      'en': 'This product will be hidden from the till catalog.',
      'sw': 'Bidhaa hii haitaonekana kwenye mauzo.',
    },
    'This product will show on the till again.': {
      'en': 'This product will show on the till again.',
      'sw': 'Bidhaa hii itaonekana tena kwenye mauzo.',
    },
    'Archive': {'en': 'Archive', 'sw': 'Ficha'},
    'Restore': {'en': 'Restore', 'sw': 'Rudisha'},
    'Product archived.': {'en': 'Product archived.', 'sw': 'Bidhaa imefichwa.'},
    'Product restored.': {
      'en': 'Product restored.',
      'sw': 'Bidhaa imerudishwa.',
    },
    'Product Detail': {'en': 'Product Detail', 'sw': 'Taarifa za bidhaa'},
    'SKU / Barcode': {'en': 'SKU / Barcode', 'sw': 'SKU / Barcode'},
    'Category': {'en': 'Category', 'sw': 'Kundi'},
    'Unit': {'en': 'Unit', 'sw': 'Kipimo'},
    'Selling price': {'en': 'Selling price', 'sw': 'Bei ya kuuza'},
    'Buying price': {'en': 'Buying price', 'sw': 'Bei ya kununua'},
    'VAT status': {'en': 'VAT status', 'sw': 'Hali ya VAT'},
    'Exempt': {'en': 'Exempt', 'sw': 'Haitozwi VAT'},
    'Standard': {'en': 'Standard', 'sw': 'Inatozwa VAT'},
    'Reorder level': {'en': 'Reorder level', 'sw': 'Kiwango cha kuagiza'},
    'Stock (this shop / all)': {
      'en': 'Stock (this shop / all)',
      'sw': 'Idadi (duka hili / yote)',
    },
    'Status': {'en': 'Status', 'sw': 'Hali'},
    'Low stock': {'en': 'Low stock', 'sw': 'Inakaribia kuisha'},
    'Stock by shop': {'en': 'Stock by shop', 'sw': 'Stoo kwa kila duka'},
    'Recent stock moves': {
      'en': 'Recent stock moves',
      'sw': 'Mabadiliko ya stoo ya karibuni',
    },
    'Restock, count or transfer': {
      'en': 'Restock, count or transfer',
      'sw': 'Ongeza, hesabu au hamisha',
    },
    'Edit product': {'en': 'Edit product', 'sw': 'Badilisha bidhaa'},
    'Restore (show on the till again)': {
      'en': 'Restore (show on the till again)',
      'sw': 'Rudisha (ionekane tena kwenye mauzo)',
    },
    'Archive (hide from the till)': {
      'en': 'Archive (hide from the till)',
      'sw': 'Ficha (isionekane kwenye mauzo)',
    },
    'None': {'en': 'None', 'sw': 'Hakuna'},
    'New Category': {'en': 'New Category', 'sw': 'Kundi jipya'},
    'Category name': {'en': 'Category name', 'sw': 'Jina la kundi'},
    'Add': {'en': 'Add', 'sw': 'Ongeza'},
    'Required': {'en': 'Required', 'sw': 'Jaza hapa'},
    'Enter a price': {'en': 'Enter a price', 'sw': 'Weka bei'},
    'Edit Product': {'en': 'Edit Product', 'sw': 'Badilisha Bidhaa'},
    'Add Product': {'en': 'Add Product', 'sw': 'Ongeza Bidhaa'},
    'SKU / Barcode (optional)': {
      'en': 'SKU / Barcode (optional)',
      'sw': 'SKU / Barcode (si lazima)',
    },
    'New category': {'en': 'New category', 'sw': 'Kundi jipya'},
    'For example pcs, kg, litre': {
      'en': 'For example pcs, kg, litre',
      'sw': 'Mfano pcs, kg, lita',
    },
    'Selling price (TZS)': {
      'en': 'Selling price (TZS)',
      'sw': 'Bei ya kuuza (TZS)',
    },
    'What the customer pays, VAT included': {
      'en': 'What the customer pays, VAT included',
      'sw': 'Anacholipa mteja, VAT ikiwemo',
    },
    'VAT is added to this price': {
      'en': 'VAT is added to this price',
      'sw': 'VAT inaongezwa kwenye bei hii',
    },
    'Buying price (TZS)': {
      'en': 'Buying price (TZS)',
      'sw': 'Bei ya kununua (TZS)',
    },
    'Shows "low stock" at or below this number': {
      'en': 'Shows "low stock" at or below this number',
      'sw': 'Utaonywa stoo ikifika idadi hii au chini yake',
    },
    'VAT-exempt product': {
      'en': 'VAT-exempt product',
      'sw': 'Bidhaa isiyotozwa VAT',
    },
    'No VAT is charged on this item': {
      'en': 'No VAT is charged on this item',
      'sw': 'Bidhaa hii haitozwi VAT',
    },
    'How many do you have now?': {
      'en': 'How many do you have now?',
      'sw': 'Una ngapi sasa?',
    },
    'Leave it empty if there are none': {
      'en': 'Leave it empty if there are none',
      'sw': 'Acha wazi kama hakuna',
    },
    'Opening stock': {'en': 'Opening stock', 'sw': 'Idadi ya kuanzia'},
    'Save Product': {'en': 'Save Product', 'sw': 'Hifadhi Bidhaa'},
    'Enter a quantity.': {'en': 'Enter a quantity.', 'sw': 'Weka idadi.'},
    'Choose the shop to move the stock to.': {
      'en': 'Choose the shop to move the stock to.',
      'sw': 'Chagua duka la kuhamishia bidhaa.',
    },
    'Restock': {'en': 'Restock', 'sw': 'Ongeza'},
    'Count': {'en': 'Count', 'sw': 'Hesabu'},
    'Transfer': {'en': 'Transfer', 'sw': 'Hamisha'},
    'Goods came in: add them to the stock.': {
      'en': 'Goods came in: add them to the stock.',
      'sw': 'Bidhaa zimeingia: ziongeze kwenye stoo.',
    },
    'Stock take: type the real number on the shelf.': {
      'en': 'Stock take: type the real number on the shelf.',
      'sw': 'Hesabu ya stoo: andika idadi halisi iliyopo.',
    },
    'Move stock from one shop to another.': {
      'en': 'Move stock from one shop to another.',
      'sw': 'Hamisha bidhaa kutoka duka moja kwenda lingine.',
    },
    'From shop': {'en': 'From shop', 'sw': 'Kutoka duka'},
    'Shop': {'en': 'Shop', 'sw': 'Duka'},
    'To shop': {'en': 'To shop', 'sw': 'Kwenda duka'},
    'Make this the new buying price': {
      'en': 'Make this the new buying price',
      'sw': 'Iwe bei mpya ya kununua',
    },
    'Note (optional)': {'en': 'Note (optional)', 'sw': 'Maelezo (si lazima)'},
    'For example Invoice 5521': {
      'en': 'For example Invoice 5521',
      'sw': 'Mfano Ankara 5521',
    },
    'Save Stock Change': {
      'en': 'Save Stock Change',
      'sw': 'Hifadhi Mabadiliko',
    },
    'Quantity on shelf': {'en': 'Quantity on shelf', 'sw': 'Idadi iliyopo'},
    'Quantity': {'en': 'Quantity', 'sw': 'Idadi'},
    'Cost per {unit} (optional)': {
      'en': 'Cost per {unit} (optional)',
      'sw': 'Gharama kwa {unit} (si lazima)',
    },
    'Defaults to {price}': {
      'en': 'Defaults to {price}',
      'sw': 'Usipojaza itakuwa {price}',
    },
    'All shops': {'en': 'All shops', 'sw': 'Maduka yote'},
    'Stock alerts': {'en': 'Stock alerts', 'sw': 'Tahadhari za stoo'},
    'Low on stock': {'en': 'Low on stock', 'sw': 'Zinazokaribia kuisha'},
    'Nothing is low on stock.': {
      'en': 'Nothing is low on stock.',
      'sw': 'Hakuna bidhaa inayokaribia kuisha.',
    },
    'Nothing is out of stock.': {
      'en': 'Nothing is out of stock.',
      'sw': 'Hakuna bidhaa iliyoisha.',
    },
    'Reorder at': {'en': 'Reorder at', 'sw': 'Agiza ikifika'},
    'Yesterday': {'en': 'Yesterday', 'sw': 'Jana'},
    'Today': {'en': 'Today', 'sw': 'Leo'},
    'Receipt no, customer, phone or TIN': {
      'en': 'Receipt no, customer, phone or TIN',
      'sw': 'Namba ya risiti, mteja, simu au TIN',
    },
    'Clear': {'en': 'Clear', 'sw': 'Futa'},
    '7 days': {'en': '7 days', 'sw': 'Siku 7'},
    '30 days': {'en': '30 days', 'sw': 'Siku 30'},
    'All sales': {'en': 'All sales', 'sw': 'Mauzo yote'},
    'Completed only': {'en': 'Completed only', 'sw': 'Yaliyokamilika tu'},
    'Voided only': {'en': 'Voided only', 'sw': 'Yaliyobatilishwa tu'},
    'No sales found for this filter.': {
      'en': 'No sales found for this filter.',
      'sw': 'Hakuna mauzo yaliyopatikana.',
    },
    'Voided': {'en': 'Voided', 'sw': 'Imebatilishwa'},
    'Revenue today': {'en': 'Revenue today', 'sw': 'Mapato ya leo'},
    'Revenue in this period': {
      'en': 'Revenue in this period',
      'sw': 'Mapato ya kipindi hiki',
    },
    'Revenue in the last {n} days': {
      'en': 'Revenue in the last {n} days',
      'sw': 'Mapato ya siku {n} zilizopita',
    },
    'to': {'en': 'to', 'sw': 'hadi'},
    '1 sale': {'en': '1 sale', 'sw': 'Mauzo 1'},
    '{n} sales': {'en': '{n} sales', 'sw': 'Mauzo {n}'},
    'profit': {'en': 'profit', 'sw': 'faida'},
    '{n} out of stock': {'en': '{n} out of stock', 'sw': '{n} zimeisha'},
    '{n} low on stock': {
      'en': '{n} low on stock',
      'sw': '{n} zinakaribia kuisha',
    },
    'Show all {n}': {'en': 'Show all {n}', 'sw': 'Onyesha zote {n}'},
    'Choose a period of up to 366 days.': {
      'en': 'Choose a period of up to 366 days.',
      'sw': 'Chagua kipindi kisichozidi siku 366.',
    },
    'Choose dates': {'en': 'Choose dates', 'sw': 'Chagua tarehe'},
    'Revenue without VAT': {
      'en': 'Revenue without VAT',
      'sw': 'Mapato bila VAT',
    },
    'Cost of goods': {'en': 'Cost of goods', 'sw': 'Gharama ya bidhaa'},
    'Profit': {'en': 'Profit', 'sw': 'Faida'},
    'Day by day': {'en': 'Day by day', 'sw': 'Siku kwa siku'},
    'Week by week': {'en': 'Week by week', 'sw': 'Wiki kwa wiki'},
    'Best sellers': {'en': 'Best sellers', 'sw': 'Zinazouzwa zaidi'},
    'Show fewer': {'en': 'Show fewer', 'sw': 'Onyesha chache'},
    'Payment methods': {'en': 'Payment methods', 'sw': 'Njia za malipo'},
    'Best': {'en': 'Best', 'sw': 'Bora'},
    'Something went wrong': {
      'en': 'Something went wrong',
      'sw': 'Kuna tatizo limetokea',
    },
    'Something went wrong. Please try again.': {
      'en': 'Something went wrong. Please try again.',
      'sw': 'Kuna tatizo limetokea. Jaribu tena.',
    },
    'move.restock': {'en': 'Restock', 'sw': 'Imeongezwa'},
    'move.sale': {'en': 'Sale', 'sw': 'Imeuzwa'},
    'move.void': {'en': 'Sale voided', 'sw': 'Mauzo yamebatilishwa'},
    'move.adjust': {'en': 'Stock count', 'sw': 'Hesabu ya stoo'},
    'move.transfer_in': {
      'en': 'Transfer in',
      'sw': 'Imeingia kutoka duka lingine',
    },
    'move.transfer_out': {
      'en': 'Transfer out',
      'sw': 'Imehamishiwa duka lingine',
    },
    'Finished': {'en': 'Out of stock', 'sw': 'Zilizoisha'},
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

/// [tr] with the {names} in the text filled in:
/// trf('{n} sales', {'n': 12}) -> "12 sales" or "Mauzo 12".
String trf(String key, Map<String, Object> values) {
  var text = tr(key);
  values.forEach((name, value) => text = text.replaceAll('{$name}', '$value'));
  return text;
}
