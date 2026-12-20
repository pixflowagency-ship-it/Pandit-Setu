import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageService extends ChangeNotifier {
  static final LanguageService _instance = LanguageService._internal();
  factory LanguageService() => _instance;
  LanguageService._internal();

  bool _isHindi = false;
  bool get isHindi => _isHindi;
  String get currentLanguageCode => _isHindi ? 'hi' : 'en';

  static const String _prefKey = 'user_selected_language';

  Future<void> loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString(_prefKey);
      if (savedLang != null) {
        _isHindi = savedLang == 'hi';
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _persistToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, _isHindi ? 'hi' : 'en');
    } catch (_) {}
  }

  void toggleLanguage() {
    _isHindi = !_isHindi;
    _persistToPrefs();
    notifyListeners();
  }

  void setHindi(bool val) {
    if (_isHindi != val) {
      _isHindi = val;
      _persistToPrefs();
      notifyListeners();
    }
  }

  void setLanguage(String langCode) {
    final bool val = langCode.toLowerCase() == 'hi';
    if (_isHindi != val) {
      _isHindi = val;
      _persistToPrefs();
      notifyListeners();
    }
  }

  /// Direct bilingual translation helper
  String tr(String enText, String hiText) {
    return _isHindi ? hiText : enText;
  }

  /// Dictionary lookup with optional fallbacks
  String t(String key, {String? enFallback, String? hiFallback}) {
    final dict = _isHindi ? _hiDictionary : _enDictionary;
    if (dict.containsKey(key)) {
      return dict[key]!;
    }
    if (_isHindi && hiFallback != null) return hiFallback;
    if (!_isHindi && enFallback != null) return enFallback;
    return enFallback ?? key;
  }

  static const Map<String, String> _enDictionary = {
    'sarv_mangal': 'SERV MANGAL',
    'sarv_mangal_tagline': 'Vedic Rituals & Astrology',
    'home': 'Home',
    'book': 'Book',
    'panchang': 'Panchang',
    'shop': 'Shop',
    'profile': 'Profile',
    'user_profile': 'User Profile',
    'edit_profile': 'Edit Profile',
    'edit_profile_sub': 'Update your devotee information',
    'my_bookings': 'My Bookings',
    'my_bookings_sub': 'View upcoming & past rituals',
    'payments': 'Payments',
    'payments_sub': 'Transaction history & wallet',
    'notifications': 'Notifications',
    'notifications_sub': 'Manage your alerts',
    'logout': 'Logout',
    'view_history': 'View History',
    'no_bookings_yet': 'No bookings yet',
    'no_bookings_sub': 'Explore rituals and book certified Vedic pandits.',
    'no_completed_bookings': 'No Completed Bookings Yet',
    'no_completed_sub': 'Your past completed rituals will appear here.',
    'no_cancelled_bookings': 'No Cancelled Bookings',
    'no_cancelled_sub': 'Cancelled ritual bookings will appear here.',
    'book_pooja': 'Book a Pooja',
    'favorite_experts': 'Favorite Experts',
    'no_favorites_yet': 'No favorite experts added yet',
    'no_favorites_sub': 'Add your trusted Vedic Pandits for one-tap booking.',
    'suggested_experts': 'Suggested Experts',
    'add': 'Add',
    'remove': 'Remove',
    'samagri_not_selected_notice': 'Pooja Samagri are not selected.',
    'samagri_selected_notice': 'Pooja Samagri are selected.',
    'online_samagri_required_notice': 'Please select Pooja Samagri to continue.',
    'not_selected': 'Not selected',
    'select_samagri': 'Select Samagri',
    'change': 'Change',
    'upcoming_rituals': 'Upcoming Rituals',
    'completed_rites': 'Completed Rites',
    'cancelled_rites': 'Cancelled',
    'no_transactions_yet': 'No payment transactions yet',
    'no_transactions_sub': 'Your booking and store payment transactions will be recorded here.',
    'no_notifications_yet': 'No notifications yet',
    'no_notifications_sub': 'Important updates regarding your rituals will appear here.',
    'verified_devotee': 'VERIFIED DEVOTEE',
    'saved_locations': 'Saved Locations for Samagri & Pooja',
    'saved_locations_sub': 'Delivery and Pandit visit addresses',
    'add_new_location': '+ Add New Location',
    'astro_quick_view': 'Astrological Quick-View',
    'astro_quick_view_sub': 'Personalized Kundli & Panchang Profile',
    'edit_kundli': 'Edit Kundli Details',
    'gotra': 'GOTRA',
    'zodiac': 'ZODIAC',
    'nakshatra': 'NAKSHATRA',
    'home_visit': 'Home Visit',
    'online_pooja': 'Online E-Pooja',
    'view_details': 'View Details',
    'reschedule': 'Reschedule',
  };

  static const Map<String, String> _hiDictionary = {
    'sarv_mangal': 'सर्व मंगल',
    'sarv_mangal_tagline': 'वैदिक अनुष्ठान एवं ज्योतिष',
    'home': 'होम',
    'book': 'पूजा बुक',
    'panchang': 'पंचांग',
    'shop': 'दुकान',
    'profile': 'प्रोफ़ाइल',
    'user_profile': 'उपयोगकर्ता प्रोफ़ाइल',
    'edit_profile': 'प्रोफ़ाइल संपादित करें',
    'edit_profile_sub': 'अपनी भक्त जानकारी अपडेट करें',
    'my_bookings': 'मेरी बुकिंग्स',
    'my_bookings_sub': 'आगामी और पिछले अनुष्ठान देखें',
    'payments': 'भुगतान',
    'payments_sub': 'लेन-देन इतिहास और विवरण',
    'notifications': 'सूचनाएं',
    'notifications_sub': 'अपनी अलर्ट्स प्रबंधित करें',
    'logout': 'लॉगआउट',
    'view_history': 'इतिहास देखें',
    'no_bookings_yet': 'अभी तक कोई बुकिंग नहीं है',
    'no_bookings_sub': 'वैदिक अनुष्ठानों का अन्वेषण करें और प्रमाणित पंडित बुक करें।',
    'no_completed_bookings': 'अभी तक कोई पूर्ण अनुष्ठान नहीं',
    'no_completed_sub': 'आपके पूर्ण अनुष्ठान यहाँ दिखाई देंगे।',
    'no_cancelled_bookings': 'कोई रद्द बुकिंग नहीं',
    'no_cancelled_sub': 'रद्द किए गए अनुष्ठान यहाँ दिखाई देंगे।',
    'book_pooja': 'पूजा बुक करें',
    'favorite_experts': 'पसंदीदा पंडित',
    'no_favorites_yet': 'अभी तक कोई पसंदीदा पंडित नहीं जोड़ा गया',
    'no_favorites_sub': 'एक-टैप बुकिंग के लिए अपने विश्वसनीय पंडितों को जोड़ें।',
    'suggested_experts': 'सुझाए गए पंडित',
    'add': 'जोड़ें',
    'remove': 'हटाएं',
    'samagri_not_selected_notice': 'पूजा सामग्री का चयन नहीं किया गया है।',
    'samagri_selected_notice': 'पूजा सामग्री का चयन किया गया है।',
    'online_samagri_required_notice': 'आगे बढ़ने के लिए पूजा सामग्री चुनें।',
    'not_selected': 'चयन नहीं किया गया',
    'select_samagri': 'सामग्री चुनें',
    'change': 'बदलें',
    'upcoming_rituals': 'आगामी अनुष्ठान',
    'completed_rites': 'पूर्ण अनुष्ठान',
    'cancelled_rites': 'रद्द अनुष्ठान',
    'no_transactions_yet': 'अभी तक कोई लेन-देन नहीं है',
    'no_transactions_sub': 'आपकी बुकिंग और स्टोर भुगतान यहाँ दिखाई देंगे।',
    'no_notifications_yet': 'कोई नई सूचना नहीं है',
    'no_notifications_sub': 'आपके अनुष्ठानों से संबंधित महत्वपूर्ण अपडेट यहाँ दिखाई देंगे।',
    'verified_devotee': 'सत्यापित भक्त',
    'saved_locations': 'पूजा एवं सामग्री हेतु सहेजे गए पते',
    'saved_locations_sub': 'डिलीवरी और पंडित जी के आगमन का पता',
    'add_new_location': '+ नया स्थान जोड़ें',
    'astro_quick_view': 'ज्योतिष संक्षिप्त विवरण',
    'astro_quick_view_sub': 'व्यक्तिगत कुंडली एवं पंचांग प्रोफ़ाइल',
    'edit_kundli': 'कुंडली विवरण संपादित करें',
    'gotra': 'गोत्र',
    'zodiac': 'राशि',
    'nakshatra': 'नक्षत्र',
    'home_visit': 'घर पर पूजा',
    'online_pooja': 'ऑनलाइन ई-पूजा',
    'view_details': 'विवरण देखें',
    'reschedule': 'समय बदलें',
  };
}

final languageService = LanguageService();
