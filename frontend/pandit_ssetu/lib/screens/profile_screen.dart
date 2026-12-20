import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/app_side_drawer.dart';
import '../user_data.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';

class _C {
  static const parchmentBg = Color(0xFFFDFAF3);
  static const warmCream = Color(0xFFFAF2DC);
  static const richAmber = Color(0xFF51381B);
  static const mediumAmber = Color(0xFF8D6A42);
  static const saffronGold = Color(0xFFE48F00);
  static const softSaffron = Color(0xFFFFF2D5);
  static const accentLine = Color(0xFFEFE5CD);
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditMode = false;

  late String _name, _phone, _email, _dob, _tob, _pob, _gotra, _zodiac, _address;

  late String _savedName = UserData.name;
  late String _savedPhone = UserData.phone;
  late String _savedEmail = UserData.email;
  late String _savedDob = UserData.dob;
  late String _savedTob = UserData.tob;
  late String _savedPob = UserData.pob;
  late String _savedGotra = UserData.gotra;
  late String _savedZodiac = UserData.zodiac;
  late String _savedAddress = UserData.address;

  List<Map<String, dynamic>> _userBookings = [];
  bool _isLoadingBookings = true;

  List<Map<String, dynamic>> _userFavorites = [];
  bool _isLoadingFavorites = true;

  bool _isUploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _resetBuffers();
    _loadUserProfile();
    _loadUserBookings();
    _loadFavorites();
    languageService.addListener(_onLangChange);
  }

  void _onLangChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    languageService.removeListener(_onLangChange);
    super.dispose();
  }

  Future<void> _loadUserBookings() async {
    setState(() => _isLoadingBookings = true);
    try {
      final list = await ApiService.getUserBookings();
      if (mounted) {
        setState(() {
          _userBookings = list;
          _isLoadingBookings = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to load user bookings in profile: $e');
      if (mounted) setState(() => _isLoadingBookings = false);
    }
  }

  Future<void> _loadFavorites() async {
    setState(() => _isLoadingFavorites = true);
    try {
      final favs = await ApiService.getFavorites();
      if (mounted) {
        setState(() {
          _userFavorites = favs;
          _isLoadingFavorites = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to load user favorites: $e');
      if (mounted) setState(() => _isLoadingFavorites = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() => _isUploadingPhoto = true);
      final bytes = await picked.readAsBytes();
      final res = await ApiService.uploadProfilePicture(bytes, filename: picked.name);

      if (res['success'] == true && res['url'] != null) {
        final newUrl = res['url'].toString();
        UserData.updateProfilePicture(newUrl);
        if (mounted) {
          setState(() => _isUploadingPhoto = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                languageService.isHindi
                    ? 'प्रोफ़ाइल फ़ोटो सफलतापूर्वक अपडेट की गई!'
                    : 'Profile photo updated successfully!',
              ),
              backgroundColor: const Color(0xFF16A34A),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        throw Exception(res['message'] ?? 'Upload failed');
      }
    } catch (e) {
      debugPrint('Photo upload error: $e');
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              languageService.isHindi
                  ? 'फ़ोटो अपलोड विफल रहा। कृपया पुनः प्रयास करें।'
                  : 'Photo upload failed. Please try again.',
            ),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _removeFavoritePandit(String panditId) async {
    try {
      final res = await ApiService.removeFavorite(panditId);
      if (res['success'] == true) {
        if (mounted) {
          setState(() {
            _userFavorites.removeWhere((f) => (f['panditId'] ?? f['id'])?.toString() == panditId);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                languageService.isHindi
                    ? 'पसंदीदा सूची से हटाया गया'
                    : 'Removed from favorites',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Failed to remove favorite: $e');
    }
  }



  void _resetBuffers() {
    _savedName = UserData.name;
    _savedPhone = UserData.phone;
    _savedEmail = UserData.email;
    _savedDob = UserData.dob;
    _savedTob = UserData.tob;
    _savedPob = UserData.pob;
    _savedGotra = UserData.gotra;
    _savedZodiac = UserData.zodiac;
    _savedAddress = UserData.address;
    _name = _savedName;
    _phone = _savedPhone;
    _email = _savedEmail;
    _dob = _savedDob;
    _tob = _savedTob;
    _pob = _savedPob;
    _gotra = _savedGotra;
    _zodiac = _savedZodiac;
    _address = _savedAddress;
  }

  Future<void> _loadUserProfile() async {
    try {
      final response = await ApiService.getProfile();
      if (response['success'] == true && response['data'] != null) {
        final Map<String, dynamic> user = response['data'] is Map<String, dynamic>
            ? (response['data']['user'] is Map<String, dynamic>
                ? response['data']['user']
                : response['data'])
            : {};

        if (user.isNotEmpty) {
          final fetchedName = (user['name'] ?? user['fullName'])?.toString();
          final fetchedPhone = user['phone']?.toString();
          final fetchedEmail = user['email']?.toString();
          final fetchedDob = user['dob']?.toString();
          final fetchedTob = user['tob']?.toString();
          final fetchedPob = user['pob']?.toString();
          final fetchedGotra = user['gotra']?.toString();
          final fetchedZodiac = user['zodiac']?.toString();
          final fetchedCity = user['city']?.toString();
          final fetchedAddress = user['address']?.toString();
          final fetchedPic = (user['profilePictureUrl'] ?? user['profilePicUrl'])?.toString();

          UserData.save(
            name: (fetchedName != null && fetchedName.trim().isNotEmpty) ? fetchedName : UserData.name,
            phone: (fetchedPhone != null && fetchedPhone.trim().isNotEmpty) ? fetchedPhone : UserData.phone,
            email: (fetchedEmail != null && fetchedEmail.trim().isNotEmpty) ? fetchedEmail : UserData.email,
            dob: (fetchedDob != null && fetchedDob.trim().isNotEmpty) ? fetchedDob : UserData.dob,
            tob: (fetchedTob != null && fetchedTob.trim().isNotEmpty) ? fetchedTob : UserData.tob,
            pob: (fetchedPob != null && fetchedPob.trim().isNotEmpty) ? fetchedPob : UserData.pob,
            gotra: (fetchedGotra != null && fetchedGotra.trim().isNotEmpty) ? fetchedGotra : UserData.gotra,
            zodiac: (fetchedZodiac != null && fetchedZodiac.trim().isNotEmpty) ? fetchedZodiac : UserData.zodiac,
            city: (fetchedCity != null && fetchedCity.trim().isNotEmpty) ? fetchedCity : UserData.city,
            address: (fetchedAddress != null && fetchedAddress.trim().isNotEmpty) ? fetchedAddress : UserData.address,
            profilePictureUrl: (fetchedPic != null && fetchedPic.trim().isNotEmpty) ? fetchedPic : UserData.profilePictureUrl,
          );
          if (mounted) {
            setState(() {
              _resetBuffers();
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Failed to load profile: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.parchmentBg,
      drawer: const AppSideDrawer(),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTopBar(context),
                        const SizedBox(height: 4),
                        _buildVedicDivider(),
                        const SizedBox(height: 18),

                        _buildSacredDevoteeCoreCard(context),
                        const SizedBox(height: 16),

                        _buildAstroQuickViewCard(),
                        const SizedBox(height: 16),

                        _buildSavedAddressesCard(),
                        const SizedBox(height: 16),

                        _buildMyBookingsCard(),
                        const SizedBox(height: 16),

                        _buildFavoriteExperts(),
                        const SizedBox(height: 16),

                        _buildAppSettingsAndAccountActions(context),
                        const SizedBox(height: 16),

                        _buildContactSupportBtn(),
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            if (_isEditMode) _buildEditDialog(context),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentPath: '/profile'),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Builder(
              builder: (ctx) => GestureDetector(
                onTap: () => Scaffold.of(ctx).openDrawer(),
                child: const Icon(Icons.menu, color: _C.richAmber, size: 26),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'SERV MANGAL',
              style: GoogleFonts.lato(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                color: _C.richAmber,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        Row(
          children: [
            GestureDetector(
              onTap: () => languageService.toggleLanguage(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: _C.softSaffron,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _C.saffronGold.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.translate, size: 16, color: _C.saffronGold),
                    const SizedBox(width: 4),
                    Text(
                      languageService.isHindi ? 'ENG' : 'हिंदी',
                      style: GoogleFonts.lato(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: _C.richAmber,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => setState(() {
                _resetBuffers();
                _isEditMode = true;
              }),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _C.softSaffron,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _C.saffronGold.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  Icons.settings_outlined,
                  color: _C.saffronGold,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVedicDivider() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, _C.accentLine],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: _C.saffronGold,
              shape: BoxShape.circle,
            ),
          ),
        ),
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _C.saffronGold, width: 1),
          ),
        ),
        const SizedBox(width: 4),
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _C.saffronGold, width: 1),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: _C.saffronGold,
              shape: BoxShape.circle,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_C.accentLine, Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSacredDevoteeCoreCard(BuildContext context) {
    final name = UserData.name.isNotEmpty
        ? UserData.name
        : (_savedName.isNotEmpty ? _savedName : (languageService.isHindi ? 'पवित्र यजमान' : 'Sacred Devotee'));
    final phone = UserData.phone.isNotEmpty
        ? UserData.phone
        : (_savedPhone.isNotEmpty ? _savedPhone : (languageService.isHindi ? 'उपलब्ध नहीं' : 'Not provided'));
    final email = UserData.email.isNotEmpty
        ? UserData.email
        : (_savedEmail.isNotEmpty ? _savedEmail : 'devotee@servmangal.com');
    final city = UserData.city.isNotEmpty ? UserData.city : 'Varanasi, UP';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _C.saffronGold.withValues(alpha: 0.4),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF51381B).withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: _isUploadingPhoto ? null : _pickAndUploadPhoto,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _C.softSaffron,
                        border: Border.all(color: _C.saffronGold, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: _C.saffronGold.withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: _isUploadingPhoto
                            ? const Center(
                                child: SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: _C.saffronGold,
                                  ),
                                ),
                              )
                            : (UserData.profilePictureUrl.isNotEmpty
                                ? Image.network(
                                    UserData.profilePictureUrl,
                                    width: 62,
                                    height: 62,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) =>
                                        Center(
                                      child: Text(
                                        name.isNotEmpty ? name[0].toUpperCase() : 'Y',
                                        style: GoogleFonts.lato(
                                          fontSize: 26,
                                          fontWeight: FontWeight.bold,
                                          color: _C.saffronGold,
                                        ),
                                      ),
                                    ),
                                  )
                                : Center(
                                    child: Text(
                                      name.isNotEmpty ? name[0].toUpperCase() : 'Y',
                                      style: GoogleFonts.lato(
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                        color: _C.saffronGold,
                                      ),
                                    ),
                                  )),
                      ),
                    ),
                    Positioned(
                      bottom: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: _C.saffronGold,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: GoogleFonts.lato(
                              fontWeight: FontWeight.bold,
                              fontSize: 19,
                              color: _C.richAmber,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => setState(() {
                            _resetBuffers();
                            _isEditMode = true;
                          }),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: _C.softSaffron,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _C.saffronGold.withValues(alpha: 0.4),
                              ),
                            ),
                            child: const Icon(
                              Icons.edit_outlined,
                              color: _C.saffronGold,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_outlined,
                          size: 14,
                          color: _C.mediumAmber,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          phone,
                          style: GoogleFonts.lato(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _C.mediumAmber,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.email_outlined,
                          size: 14,
                          color: _C.mediumAmber,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            email,
                            style: GoogleFonts.lato(
                              fontSize: 12,
                              color: _C.mediumAmber,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: _C.accentLine),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.green.withValues(alpha: 0.4),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user,
                      color: Colors.green,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'VERIFIED DEVOTEE',
                      style: GoogleFonts.lato(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: _C.saffronGold,
                    size: 14,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    city,
                    style: GoogleFonts.lato(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _C.richAmber,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAstroQuickViewCard() {
    final gotra = UserData.gotra.isNotEmpty
        ? UserData.gotra
        : (_savedGotra.isNotEmpty ? _savedGotra : 'Kashyap');
    final zodiac = UserData.zodiac.isNotEmpty
        ? UserData.zodiac
        : (_savedZodiac.isNotEmpty ? _savedZodiac : 'Simha (Leo)');

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.accentLine, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF51381B).withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _C.softSaffron,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: _C.saffronGold,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Astrological Quick-View',
                    style: GoogleFonts.lato(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: _C.richAmber,
                    ),
                  ),
                  Text(
                    'Personalized Kundli & Panchang Profile',
                    style: GoogleFonts.lato(
                      fontSize: 11,
                      color: _C.mediumAmber,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _buildAstroTagChip(
                  icon: Icons.temple_hindu,
                  label: 'GOTRA',
                  value: gotra,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildAstroTagChip(
                  icon: Icons.brightness_5,
                  label: 'ZODIAC',
                  value: zodiac,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildAstroTagChip(
                  icon: Icons.nightlight_round,
                  label: 'NAKSHATRA',
                  value: 'Purva Phalguni',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => setState(() {
                _resetBuffers();
                _isEditMode = true;
              }),
              icon:
                  const Icon(Icons.edit_note, color: _C.saffronGold, size: 20),
              label: Text(
                'Edit Kundli Details',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: _C.saffronGold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _C.saffronGold, width: 1.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                backgroundColor: _C.softSaffron.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAstroTagChip({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: _C.warmCream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.accentLine, width: 0.8),
      ),
      child: Column(
        children: [
          Icon(icon, color: _C.saffronGold, size: 18),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.lato(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              color: _C.mediumAmber,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.lato(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: _C.richAmber,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildSavedAddressesCard() {
    final city = UserData.city.isNotEmpty ? UserData.city : 'Mumbai';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.accentLine, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF51381B).withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _C.softSaffron,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: _C.saffronGold,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Saved Locations for Samagri & Pooja',
                      style: GoogleFonts.lato(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: _C.richAmber,
                      ),
                    ),
                    Text(
                      'Delivery and Pandit visit addresses',
                      style: GoogleFonts.lato(
                        fontSize: 11,
                        color: _C.mediumAmber,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          _buildAddressTile(
            title: 'Home (Primary)',
            address: _address.isNotEmpty
                ? _address
                : 'Flat 402, Shivam Apts, MG Road, $city - 400001',
            icon: Icons.home_outlined,
            isPrimary: true,
            onEdit: () => _showEditAddressDialog(
              _address.isNotEmpty
                  ? _address
                  : 'Flat 402, Shivam Apts, MG Road, $city - 400001',
            ),
          ),
          const SizedBox(height: 8),

          _buildAddressTile(
            title: 'Temple / Event Venue',
            address: 'Plot 12, Sector 14, Near Hanuman Mandir',
            icon: Icons.temple_hindu_outlined,
            isPrimary: false,
            onEdit: () => _showEditAddressDialog(
              'Plot 12, Sector 14, Near Hanuman Mandir',
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => _showAddAddressDialog(),
              icon: const Icon(
                Icons.add_location_alt_outlined,
                color: _C.saffronGold,
                size: 18,
              ),
              label: Text(
                '+ Add New Location',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: _C.saffronGold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _C.saffronGold, width: 1.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressTile({
    required String title,
    required String address,
    required IconData icon,
    required bool isPrimary,
    VoidCallback? onEdit,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _C.warmCream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.accentLine),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _C.softSaffron,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _C.saffronGold.withValues(alpha: 0.4)),
            ),
            child: Icon(icon, color: _C.saffronGold, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.lato(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: _C.richAmber,
                      ),
                    ),
                    if (isPrimary) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _C.saffronGold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'DEFAULT',
                          style: GoogleFonts.lato(
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            color: _C.saffronGold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  address,
                  style: GoogleFonts.lato(
                    fontSize: 11,
                    color: _C.mediumAmber,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.edit_outlined,
              color: _C.mediumAmber,
              size: 18,
            ),
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }

  Future<void> _saveAddress(String newAddress) async {
    final trimmed = newAddress.trim();
    if (trimmed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Address cannot be empty',
            style: GoogleFonts.lato(color: Colors.white),
          ),
          backgroundColor: Colors.red.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      final res = await ApiService.updateProfile({'address': trimmed});
      if (res['success'] == true) {
        UserData.save(
          name: UserData.name,
          phone: UserData.phone,
          email: UserData.email,
          dob: UserData.dob,
          tob: UserData.tob,
          pob: UserData.pob,
          gotra: UserData.gotra,
          zodiac: UserData.zodiac,
          city: UserData.city,
          address: trimmed,
        );
        if (mounted) {
          setState(() {
            _savedAddress = trimmed;
            _address = trimmed;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Address updated successfully on server!',
                style: GoogleFonts.lato(color: Colors.white),
              ),
              backgroundColor: _C.saffronGold,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        throw Exception(res['error']?['message'] ?? 'Failed to update address');
      }
    } catch (e) {
      if (mounted) {
        final cleanMsg = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Address update failed: $cleanMsg',
              style: GoogleFonts.lato(color: Colors.white),
            ),
            backgroundColor: Colors.red.shade800,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showEditAddressDialog(String currentAddress) {
    final addrCtrl = TextEditingController(text: currentAddress);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _C.parchmentBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Edit Address',
          style: GoogleFonts.lato(
            fontWeight: FontWeight.bold,
            color: _C.richAmber,
          ),
        ),
        content: TextField(
          controller: addrCtrl,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Full Address',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                Text('Cancel', style: GoogleFonts.lato(color: _C.mediumAmber)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _saveAddress(addrCtrl.text);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.saffronGold,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Save',
              style: GoogleFonts.lato(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddAddressDialog() {
    final addrCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _C.parchmentBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Add New Location',
          style: GoogleFonts.lato(
            fontWeight: FontWeight.bold,
            color: _C.richAmber,
          ),
        ),
        content: TextField(
          controller: addrCtrl,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Full Address',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                Text('Cancel', style: GoogleFonts.lato(color: _C.mediumAmber)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _saveAddress(addrCtrl.text);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.saffronGold,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Save',
              style: GoogleFonts.lato(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyBookingsCard() {
    return Container(
      decoration: BoxDecoration(
        color: _C.warmCream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.accentLine, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF51381B).withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                languageService.isHindi ? 'मेरी बुकिंग्स' : 'My Bookings',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: _C.richAmber,
                ),
              ),
              GestureDetector(
                onTap: () => context.push('/bookings'),
                child: Text(
                  languageService.isHindi ? 'इतिहास देखें' : 'View History',
                  style: GoogleFonts.lato(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: _C.saffronGold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_isLoadingBookings)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _C.saffronGold,
                ),
              ),
            )
          else if (_userBookings.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: _C.softSaffron,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _C.saffronGold.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Icon(
                      Icons.calendar_month_outlined,
                      color: _C.saffronGold,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    languageService.isHindi
                        ? 'अभी तक कोई बुकिंग नहीं है'
                        : 'No bookings yet',
                    style: GoogleFonts.lato(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _C.richAmber,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    languageService.isHindi
                        ? 'वैदिक अनुष्ठानों का अन्वेषण करें और प्रमाणित पंडित बुक करें।'
                        : 'Explore rituals and book certified Vedic pandits.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lato(
                      fontSize: 12,
                      color: _C.mediumAmber,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () => context.push('/book'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _C.saffronGold,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      languageService.isHindi ? 'पूजा बुक करें' : 'Book a Pooja',
                      style: GoogleFonts.lato(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Builder(
              builder: (ctx) {
                final b = _userBookings.first;
                final poojaName = b['pooja']?['name'] ??
                    b['poojaTitle'] ??
                    b['serviceName'] ??
                    (languageService.isHindi ? 'वैदिक पूजा' : 'Vedic Pooja');
                final panditName = b['pandit']?['name'] ??
                    (b['panditName'] != null &&
                            b['panditName'].toString().isNotEmpty
                        ? b['panditName']
                        : (languageService.isHindi
                            ? 'प्रमाणित वैदिक पंडित जल्द नियुक्त होंगे'
                            : 'Certified Vedic Pandit will be assigned soon'));
                final dateStr = (b['scheduledDate'] ??
                        b['bookingDate'] ??
                        b['date'] ??
                        '')
                    .toString();
                final timeStr = (b['scheduledTime'] ??
                        b['timeSlot'] ??
                        b['slot'] ??
                        '')
                    .toString();
                final status = (b['status'] ?? 'UPCOMING').toString().toUpperCase();
                final mode = (b['bookingMode']?.toString().toUpperCase() == 'ONLINE')
                    ? (languageService.isHindi ? 'ऑनलाइन ई-पूजा' : 'Online E-Pooja')
                    : (languageService.isHindi ? 'घर पर पूजा' : 'Home Visit');

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFFF3E0),
                              ),
                              child: const Icon(
                                Icons.temple_hindu,
                                color: Color(0xFFE8920A),
                                size: 36,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _C.saffronGold
                                            .withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: _C.saffronGold
                                              .withValues(alpha: 0.5),
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Text(
                                        status,
                                        style: GoogleFonts.lato(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 9,
                                          letterSpacing: 0.5,
                                          color: _C.saffronGold,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      dateStr.isNotEmpty
                                          ? dateStr.split('T').first
                                          : (languageService.isHindi
                                              ? 'आगामी'
                                              : 'Upcoming'),
                                      style: GoogleFonts.lato(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        color: _C.richAmber,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  poojaName,
                                  style: GoogleFonts.lato(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: _C.richAmber,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  panditName,
                                  style: GoogleFonts.lato(
                                    fontSize: 12,
                                    color: _C.mediumAmber,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.schedule,
                                      color: _C.saffronGold,
                                      size: 13,
                                    ),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        timeStr.isNotEmpty
                                            ? '$timeStr  –  $mode'
                                            : mode,
                                        style: GoogleFonts.lato(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11.5,
                                          color: _C.richAmber,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => context.push('/bookings'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEEEEEE),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                minimumSize: const Size(0, 40),
                                elevation: 0,
                              ),
                              child: Text(
                                languageService.isHindi
                                    ? 'विवरण देखें'
                                    : 'View Details',
                                style: GoogleFonts.lato(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF3D2200),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              height: 40,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFFF18C16),
                                    Color(0xFFE5A93B),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ElevatedButton(
                                onPressed: () => context.push('/bookings'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  minimumSize: const Size(0, 40),
                                ),
                                child: Text(
                                  languageService.isHindi
                                      ? 'रीशेड्यूल'
                                      : 'Reschedule',
                                  style: GoogleFonts.lato(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFavoriteExperts() {
    return Container(
      decoration: BoxDecoration(
        color: _C.warmCream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.accentLine, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF51381B).withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            languageService.isHindi ? 'पसंदीदा पंडित' : 'Favorite Experts',
            style: GoogleFonts.lato(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: _C.richAmber,
            ),
          ),
          const SizedBox(height: 16),
          if (_isLoadingFavorites)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _C.saffronGold,
                ),
              ),
            )
          else if (_userFavorites.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _C.accentLine, width: 0.6),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.favorite_border,
                    size: 32,
                    color: _C.saffronGold,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    languageService.isHindi
                        ? 'अभी तक कोई पसंदीदा पंडित नहीं जोड़ा गया'
                        : 'No favorite experts added yet',
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _C.richAmber,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    languageService.isHindi
                        ? 'अपने विश्वसनीय वैदिक आचार्यों को पसंदीदा सूची में जोड़ें।'
                        : 'Add your trusted Vedic scholars and Acharyas.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lato(
                      fontSize: 12,
                      color: _C.mediumAmber,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () => context.push('/book'),
                    icon: const Icon(Icons.add, size: 16, color: _C.saffronGold),
                    label: Text(
                      languageService.isHindi ? 'पंडित खोजें' : 'Browse Pandits',
                      style: GoogleFonts.lato(
                        fontWeight: FontWeight.bold,
                        color: _C.saffronGold,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ..._userFavorites.map((fav) {
                    final pId = (fav['panditId'] ?? fav['id'])?.toString() ?? '';
                    final pName = fav['pandit']?['name'] ?? fav['name'] ?? 'Vedic Acharya';
                    final pRating = fav['pandit']?['rating'] ?? fav['rating'] ?? '4.9';
                    final pPhoto = fav['pandit']?['profilePictureUrl'] ?? fav['photoUrl'];

                    return Container(
                      margin: const EdgeInsets.only(right: 14),
                      child: Column(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: _C.saffronGold, width: 1.5),
                                  color: _C.softSaffron,
                                ),
                                child: ClipOval(
                                  child: pPhoto != null && pPhoto.toString().isNotEmpty
                                      ? Image.network(
                                          pPhoto.toString(),
                                          fit: BoxFit.cover,
                                          errorBuilder: (c, e, s) => const Icon(
                                            Icons.person,
                                            color: _C.saffronGold,
                                            size: 32,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.person,
                                          color: _C.saffronGold,
                                          size: 32,
                                        ),
                                ),
                              ),
                              Positioned(
                                top: -2,
                                right: -2,
                                child: GestureDetector(
                                  onTap: () => _removeFavoritePandit(pId),
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFD32F2F),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            width: 72,
                            child: Text(
                              pName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.lato(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _C.richAmber,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star,
                                color: _C.saffronGold,
                                size: 11,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '$pRating ★',
                                style: GoogleFonts.lato(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: _C.mediumAmber,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                  GestureDetector(
                    onTap: () => context.push('/book'),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _C.saffronGold.withValues(alpha: 0.7),
                              width: 1.5,
                            ),
                            color: Colors.white,
                          ),
                          child: const Icon(
                            Icons.add,
                            color: _C.saffronGold,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          languageService.isHindi ? 'जोड़ें' : 'Add',
                          style: GoogleFonts.lato(
                            fontSize: 11,
                            color: _C.mediumAmber,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAppSettingsAndAccountActions(BuildContext context) {
    final items = [
      {
        'icon': Icons.history,
        'label': languageService.isHindi ? 'बुकिंग इतिहास' : 'My Bookings History',
        'sub': languageService.isHindi ? 'आगामी और पिछले अनुष्ठान देखें' : 'View upcoming & past pooja bookings',
        'onTap': () => context.push('/bookings'),
        'isDestructive': false,
      },
      {
        'icon': Icons.account_balance_wallet_outlined,
        'label': languageService.isHindi ? 'भुगतान और लेनदेन' : 'Payments & Transactions',
        'sub': languageService.isHindi ? 'लेनदेन इतिहास और रसीदें' : 'Payment history & transaction records',
        'onTap': () => context.push('/payments'),
        'isDestructive': false,
      },
      {
        'icon': Icons.notifications_outlined,
        'label': languageService.isHindi ? 'सूचनाएं' : 'Notifications',
        'sub': languageService.isHindi ? 'अलर्ट और संदेश देखें' : 'View alerts & puja updates',
        'onTap': () => context.push('/notifications'),
        'isDestructive': false,
      },
      {
        'icon': Icons.badge_outlined,
        'label': languageService.isHindi ? 'यजमान प्रोफ़ाइल विवरण' : 'My Devotee Profile Details',
        'sub': languageService.isHindi ? 'संपूर्ण प्रोफ़ाइल देखें' : 'View full devotee record specs',
        'onTap': () => context.push('/profile/detail'),
        'isDestructive': false,
      },
      {
        'icon': Icons.language,
        'label': languageService.isHindi ? 'भाषा (Language)' : 'Language (भाषा)',
        'sub': languageService.isHindi ? 'वर्तमान: हिंदी (English में बदलें)' : 'Current: English (Switch to हिंदी)',
        'onTap': () => languageService.toggleLanguage(),
        'isDestructive': false,
      },
      {
        'icon': Icons.headset_mic_outlined,
        'label': languageService.isHindi ? 'सहायता और संपर्क' : 'Help & Support',
        'sub': languageService.isHindi ? 'सपोर्ट टीम से संपर्क करें' : 'Contact support team & FAQs',
        'onTap': () => context.push('/support'),
        'isDestructive': false,
      },
      {
        'icon': Icons.privacy_tip_outlined,
        'label': languageService.isHindi ? 'गोपनीयता एवं शर्तें' : 'Privacy & Terms',
        'sub': languageService.isHindi ? 'ऐप उपयोग नीति' : 'App usage policy & privacy standards',
        'onTap': () {},
        'isDestructive': false,
      },
      {
        'icon': Icons.logout,
        'label': languageService.isHindi ? 'लॉगआउट' : 'Logout',
        'sub': languageService.isHindi ? 'सत्र समाप्त करें' : 'Clear session & sign out of app',
        'onTap': () => _handleLogout(context),
        'isDestructive': true,
      },
    ];

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.accentLine, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF51381B).withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
            child: Text(
              'App Settings & Account Actions',
              style: GoogleFonts.lato(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: _C.richAmber,
              ),
            ),
          ),
          const Divider(height: 1, color: _C.accentLine),
          Column(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final isLast = i == items.length - 1;
              final isDestructive = item['isDestructive'] as bool;
              final itemColor =
                  isDestructive ? const Color(0xFFD32F2F) : _C.richAmber;
              final iconColor =
                  isDestructive ? const Color(0xFFD32F2F) : _C.saffronGold;
              final iconBg =
                  isDestructive ? const Color(0xFFFFEBEE) : _C.softSaffron;

              return Column(
                children: [
                  InkWell(
                    onTap: item['onTap'] as VoidCallback,
                    borderRadius: BorderRadius.vertical(
                      top: i == 0 ? const Radius.circular(0) : Radius.zero,
                      bottom: isLast ? const Radius.circular(22) : Radius.zero,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: iconBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: iconColor.withValues(alpha: 0.3),
                                width: 0.8,
                              ),
                            ),
                            child: Icon(
                              item['icon'] as IconData,
                              color: iconColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['label'] as String,
                                  style: GoogleFonts.lato(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: itemColor,
                                  ),
                                ),
                                Text(
                                  item['sub'] as String,
                                  style: GoogleFonts.lato(
                                    fontSize: 11,
                                    color: isDestructive
                                        ? const Color(0xFFE57373)
                                        : _C.mediumAmber,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            color: isDestructive
                                ? const Color(0xFFD32F2F)
                                : _C.mediumAmber,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!isLast)
                    const Divider(
                      height: 1,
                      color: _C.accentLine,
                      indent: 16,
                      endIndent: 16,
                    ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _C.parchmentBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Confirm Logout',
          style: GoogleFonts.lato(
            fontWeight: FontWeight.bold,
            color: _C.richAmber,
          ),
        ),
        content: Text(
          'Are you sure you want to log out of your SERV MANGAL devotee account?',
          style: GoogleFonts.lato(color: _C.mediumAmber),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.lato(color: _C.mediumAmber),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F),
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              'Logout',
              style: GoogleFonts.lato(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      UserData.clear();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');
      await prefs.remove('user');
      if (context.mounted) {
        context.go('/role-select');
      }
    }
  }

  Widget _buildContactSupportBtn() {
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        color: _C.saffronGold,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: _C.saffronGold.withValues(alpha: 0.4),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.headset_mic_outlined,
            color: Colors.white,
            size: 22,
          ),
          const SizedBox(width: 10),
          Text(
            'Contact Support',
            style: GoogleFonts.lato(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditDialog(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.45),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
          decoration: BoxDecoration(
            color: _C.parchmentBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _C.saffronGold, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
                child: Row(
                  children: [
                    const Icon(Icons.edit, color: _C.saffronGold, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Sacred Devotee Core',
                      style: GoogleFonts.lato(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: _C.richAmber,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => setState(() => _isEditMode = false),
                      icon: const Icon(Icons.close, color: _C.richAmber),
                    ),
                  ],
                ),
              ),
              const Divider(color: _C.accentLine, height: 1),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DEVOTEE RECORD FORM',
                        style: GoogleFonts.lato(
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                          letterSpacing: 1.0,
                          color: _C.saffronGold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _editField(
                        'Full Name',
                        _name,
                        Icons.person_outline,
                        (v) => setState(() => _name = v),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _editField(
                              'Gotra',
                              _gotra,
                              Icons.location_on_outlined,
                              (v) => setState(() => _gotra = v),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _editField(
                              'Zodiac',
                              _zodiac,
                              Icons.auto_awesome_outlined,
                              (v) => setState(() => _zodiac = v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _editField(
                        'Date of Birth (DD-MM-YYYY)',
                        _dob,
                        Icons.cake_outlined,
                        (v) => setState(() => _dob = v),
                        keyboard: TextInputType.number,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _editField(
                              'Time of Birth',
                              _tob,
                              Icons.schedule_outlined,
                              (v) => setState(() => _tob = v),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: _editField(
                              'Place of Birth',
                              _pob,
                              Icons.place_outlined,
                              (v) => setState(() => _pob = v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _editField(
                        'Phone Number',
                        _phone,
                        Icons.phone_outlined,
                        (v) => setState(() => _phone = v),
                        keyboard: TextInputType.phone,
                      ),
                      const SizedBox(height: 12),
                      _editField(
                        'Email Address',
                        _email,
                        Icons.email_outlined,
                        (v) => setState(() => _email = v),
                        keyboard: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            setState(() {
                              _savedName = _name;
                              _savedPhone = _phone;
                              _savedEmail = _email;
                              _savedDob = _dob;
                              _savedTob = _tob;
                              _savedPob = _pob;
                              _savedGotra = _gotra;
                              _savedZodiac = _zodiac;
                              _isEditMode = false;
                            });
                            UserData.save(
                              name: _name,
                              phone: _phone,
                              email: _email,
                              dob: _dob,
                              tob: _tob,
                              pob: _pob,
                              gotra: _gotra,
                              zodiac: _zodiac,
                            );
                            try {
                              await ApiService.updateProfile({
                                'fullName': _name,
                                if (_email.isNotEmpty) 'email': _email,
                                if (_dob.isNotEmpty) 'dob': _dob,
                                if (_tob.isNotEmpty) 'tob': _tob,
                                if (_pob.isNotEmpty) 'pob': _pob,
                                if (_gotra.isNotEmpty) 'gotra': _gotra,
                                if (_zodiac.isNotEmpty) 'zodiac': _zodiac,
                              });
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Devotee profile saved to server 🙏'),
                                    backgroundColor: Color(0xFFD97706),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            } catch (e) {
                              debugPrint('Error persisting profile to server: $e');
                              if (context.mounted) {
                                final cleanMsg = e.toString().replaceAll('Exception: ', '');
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Failed to update profile: $cleanMsg'),
                                    backgroundColor: Colors.red[700],
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.check, size: 18),
                          label: Text(
                            'Apply Devotee Record Changes',
                            style: GoogleFonts.lato(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _C.saffronGold,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _editField(
    String label,
    String value,
    IconData icon,
    ValueChanged<String> onChanged, {
    TextInputType keyboard = TextInputType.text,
  }) {
    return TextFormField(
      initialValue: value,
      onChanged: onChanged,
      keyboardType: keyboard,
      style: GoogleFonts.lato(fontSize: 14, color: _C.richAmber),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.lato(fontSize: 13, color: _C.mediumAmber),
        prefixIcon: Icon(icon, color: _C.saffronGold, size: 20),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 12,
          horizontal: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _C.accentLine),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _C.accentLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _C.saffronGold, width: 1.5),
        ),
      ),
    );
  }
}
