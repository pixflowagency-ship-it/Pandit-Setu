import 'package:shared_preferences/shared_preferences.dart';

class UserData {
  static String name   = '';
  static String phone  = '';
  static String email  = '';
  static String dob    = '';
  static String tob    = '';
  static String pob    = '';
  static String gotra  = '';
  static String zodiac = '';
  static String city   = '';
  static String address = '';
  static String profilePictureUrl = '';
  static String activeChallengeId = '';

  static void save({
    String? name,
    String? phone,
    String? email,
    String? dob,
    String? tob,
    String? pob,
    String? gotra,
    String? zodiac,
    String? city,
    String? address,
    String? profilePictureUrl,
  }) {
    if (name != null) UserData.name = name;
    if (phone != null) UserData.phone = phone;
    if (email != null) UserData.email = email;
    if (dob != null) UserData.dob = dob;
    if (tob != null) UserData.tob = tob;
    if (pob != null) UserData.pob = pob;
    if (gotra != null) UserData.gotra = gotra;
    if (zodiac != null) UserData.zodiac = zodiac;
    if (city != null) UserData.city = city;
    if (address != null) UserData.address = address;
    if (profilePictureUrl != null) UserData.profilePictureUrl = profilePictureUrl;

    _persistToPrefs();
  }

  static void updateProfilePicture(String url) {
    UserData.profilePictureUrl = url;
    _persistToPrefs();
  }

  static Future<void> _persistToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_name', name);
      await prefs.setString('user_phone', phone);
      await prefs.setString('user_email', email);
      await prefs.setString('user_dob', dob);
      await prefs.setString('user_tob', tob);
      await prefs.setString('user_pob', pob);
      await prefs.setString('user_gotra', gotra);
      await prefs.setString('user_zodiac', zodiac);
      await prefs.setString('user_city', city);
      await prefs.setString('user_address', address);
      await prefs.setString('user_profile_picture_url', profilePictureUrl);
    } catch (_) {}
  }

  static Future<void> loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      name   = prefs.getString('user_name') ?? name;
      phone  = prefs.getString('user_phone') ?? phone;
      email  = prefs.getString('user_email') ?? email;
      dob    = prefs.getString('user_dob') ?? dob;
      tob    = prefs.getString('user_tob') ?? tob;
      pob    = prefs.getString('user_pob') ?? pob;
      gotra  = prefs.getString('user_gotra') ?? gotra;
      zodiac = prefs.getString('user_zodiac') ?? zodiac;
      city   = prefs.getString('user_city') ?? city;
      address = prefs.getString('user_address') ?? address;
      profilePictureUrl = prefs.getString('user_profile_picture_url') ?? profilePictureUrl;
    } catch (_) {}
  }

  static Future<void> clear() async {
    name = phone = email = dob = tob = pob = gotra = zodiac = city = address = profilePictureUrl = activeChallengeId = '';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('user_name');
      await prefs.remove('user_phone');
      await prefs.remove('user_email');
      await prefs.remove('user_dob');
      await prefs.remove('user_tob');
      await prefs.remove('user_pob');
      await prefs.remove('user_gotra');
      await prefs.remove('user_zodiac');
      await prefs.remove('user_city');
      await prefs.remove('user_address');
      await prefs.remove('user_profile_picture_url');
    } catch (_) {}
  }

  static bool get hasData => name.isNotEmpty || phone.isNotEmpty;
}
