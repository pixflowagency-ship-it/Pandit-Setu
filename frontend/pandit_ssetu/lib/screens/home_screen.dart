import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../widgets/pooja_detail_modal.dart';
import '../widgets/pandit_chat_modal.dart';
import '../widgets/consultation_flow_modal.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/app_side_drawer.dart';
import '../widgets/neumorphic_button.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';
import '../services/app_config_service.dart';
import '../models/app_ui_config.dart';
import '../utils/carousel_pooja_mapper.dart';

class ArcClipShape extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width, size.height - 35);
    path.quadraticBezierTo(
      size.width / 2,
      size.height + 15,
      0,
      size.height - 35,
    );
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> _bookings = [];
  Timer? _countdownTimer;
  Timer? _carouselTimer;
  Timer? _rarestTimer;
  int _secondsRemaining = 21 * 3600 + 14 * 60 + 5;
  int _currentSlideIndex = 0;
  int _currentRarestIndex = 0;
  final PageController _pageController = PageController();
  final PageController _rarestPageController = PageController(viewportFraction: 0.86);



  void _onLanguageChange() {
    if (mounted) setState(() {});
  }

  void _onConfigChange() {
    if (mounted) {
      final slides = appConfigService.config.heroSlides.isNotEmpty
          ? appConfigService.config.heroSlides
          : AppUiConfig.defaultHeroSlides;
      if (_currentSlideIndex >= slides.length) {
        _currentSlideIndex = 0;
      }
      setState(() {});
    }
  }

  Future<void> _handlePullToRefresh() async {
    await Future.wait([
      _loadBookings(),
      appConfigService.fetchRemoteConfig(force: true),
    ]);
  }

  @override
  void initState() {
    super.initState();
    languageService.addListener(_onLanguageChange);
    appConfigService.addListener(_onConfigChange);
    appConfigService.fetchRemoteConfig();
    _loadBookings();
    _startTimer();
    _startCarouselTimer();
    _startRarestTimer();
  }

  void _startTimer() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (_secondsRemaining > 0) {
            _secondsRemaining--;
          } else {
            _countdownTimer?.cancel();
          }
        });
      }
    });
  }

  void _startCarouselTimer() {
    _carouselTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (mounted && _pageController.hasClients) {
        final slides = appConfigService.config.heroSlides.isNotEmpty
            ? appConfigService.config.heroSlides
            : AppUiConfig.defaultHeroSlides;
        if (slides.isEmpty) return;
        final nextSlide = (_currentSlideIndex + 1) % slides.length;
        _pageController.animateToPage(
          nextSlide,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _startRarestTimer() {
    _rarestTimer = Timer.periodic(const Duration(milliseconds: 3500), (timer) {
      if (mounted && _rarestPageController.hasClients) {
        final nextIndex = (_currentRarestIndex + 1) % 3;
        _rarestPageController.animateToPage(
          nextIndex,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    languageService.removeListener(_onLanguageChange);
    appConfigService.removeListener(_onConfigChange);
    _countdownTimer?.cancel();
    _carouselTimer?.cancel();
    _rarestTimer?.cancel();
    _pageController.dispose();
    _rarestPageController.dispose();
    super.dispose();
  }


  String _getCountdownString() {
    final hours = _secondsRemaining ~/ 3600;
    final minutes = (_secondsRemaining % 3600) ~/ 60;
    final seconds = _secondsRemaining % 60;
    return 'Starts in ${hours}h ${minutes}m ${seconds}s';
  }

  Future<void> _loadBookings() async {
    try {
      final list = await ApiService.getUserBookings();
      if (mounted) {
        setState(() {
          _bookings = list;
        });
      }
    } catch (_) {
      // Ignore error for now
    }
  }

  static const List<PoojaDetail> _trendingRituals = [
    PoojaDetail(
      id: '9ae802b2-95f9-4461-af5a-e7c32d6fb1af',
      title: 'Griha Pravesh Pooja',
      category: 'Ghar & Jeevan',
      imageUrl:
          'https://images.unsplash.com/photo-1621252179027-94459d278660?w=500',
      isPopular: true,
      duration: '1-3 Hour',
      durationBreakdown: '30 mins setup • 2.5 hours Vastu Shanti & Havan by 2 Pandits',
      description:
          'Auspicious ritual for entering a new home. Purifies the space of negative energies, establishes positive vibrations, and invokes Mahalakshmi & Ganesha.',
      spiritualSignificance:
          'Ensures that the new residence is filled with peace, wealth, health, and protection from all subtle negative forces.',
      inclusions: [
        '2 Certified Vedic Scholars',
        'Complete Sacred Vastu Shanti & Havan Samagri Kit',
        'Milk Boiling Rites (Doodh Ufalna) Guidance',
        'Toran & Threshold (Dwar Pujan) Kit',
      ],
      chantingDetails: [
        'Vastu Purusha Mantras',
        'Ganapati Atharvashirsha',
        'Navagraha Mantra Jaap',
      ],
      standardPrice: 5100.0,
      samagriPrice: 1275.0,
      originalPrice: 7650.0,
      availability: 'Available Tomorrow',
    ),
    PoojaDetail(
      id: '92086a65-41a9-4545-9588-6f35c8bb8b6b',
      title: 'Satyanarayan Katha',
      category: 'Ghar & Jeevan',
      imageUrl:
          'https://images.unsplash.com/photo-1605152276897-4f618f831968?w=500',
      isPopular: true,
      duration: '1-3 Hour',
      durationBreakdown:
          '30 mins setup • 2.0 hours main ritual & katha recitation by 1 Pandit',
      description:
          'Shri Satyanarayan Pooja is performed to seek divine blessings of Lord Vishnu for prosperity, health, and family harmony.',
      spiritualSignificance:
          'Reciting the Satyanarayan Katha invokes truth (Satya) and divine consciousness, removing negative energy and showering infinite prosperity.',
      inclusions: [
        '1 Certified Acharya (Vedic Scholar)',
        'Complete Sacred Havan & Samagri Kit (Pure Desi Ghee)',
        'Kalash Sthapana & Panchamrit setup',
        'Satyanarayan Vrat Katha Book & Prashad',
      ],
      chantingDetails: [
        'Vishnu Sahasranama Stotram',
        '108 Gayatri Mantra Recitation',
        'Satyanarayan Ashtothara Shatanamavali',
      ],
      standardPrice: 2100.0,
      samagriPrice: 525.0,
      originalPrice: 3150.0,
      availability: 'Available Daily',
    ),
    PoojaDetail(
      id: 'ec3b0465-06c0-4621-addc-d2e6fbcb2291',
      title: 'Vastu Shanti Pooja',
      category: 'Ghar & Jeevan',
      imageUrl:
          'https://images.unsplash.com/photo-1558618666-fcd25c85cd64?w=500',
      isPopular: true,
      duration: '1-7 Days',
      durationBreakdown: 'Full traditional Vastu rectifications & grand Havan by 5 to 7 Pandits',
      description:
          'Specialized ritual designed to rectify architectural and directional Vastu doshas in living or office premises.',
      spiritualSignificance:
          'Harmonizes the five elements (Pancha Bhoota) within the premises for maximum comfort, prosperity, and peace.',
      inclusions: [
        '5 to 7 Senior Vedic Acharyas',
        'Grand Vastu Shanti Havan & Herbs Kit',
        'Vastu Yantra Installation & Copper Pyramid Setup',
      ],
      chantingDetails: [
        'Dikpalaka Invocation & Vastu Purusha Suktam',
        'Panch Bhoota & Navagraha Mantras',
      ],
      standardPrice: 51000.0,
      samagriPrice: 12750.0,
      originalPrice: 76500.0,
      availability: 'Book 3 Days Prior',
    ),
    PoojaDetail(
      id: '67e77a47-8ffb-403a-bc64-c948ab5e2abc',
      title: 'Navratri Pooja',
      category: 'Festival Special Pooja',
      imageUrl: 'https://images.unsplash.com/photo-1601050690597-df0568f70950?w=500',
      isPopular: true,
      duration: '9 Days',
      durationBreakdown: 'Daily Kalash Sthapana, Chandi Path & Grand Havan by certified Acharyas',
      description: 'Nine-day auspicious invocation of Goddess Durga for spiritual empowerment and family protection.',
      spiritualSignificance: 'Purifies inner and outer obstacles, invoking Shakti and peace.',
      inclusions: [
        'Certified Vedic Acharyas',
        'Navratri Kalash Sthapana Samagri',
        'Daily Durga Saptashati Path Guidance',
      ],
      chantingDetails: [
        'Durga Suktam',
        'Saptashati Chandi Mantras',
      ],
      standardPrice: 21000.0,
      samagriPrice: 5250.0,
      originalPrice: 31500.0,
      availability: 'Festival Special',
    ),
    PoojaDetail(
      id: '9484cd34-05de-4b00-9621-b190d075be33',
      title: 'Mahamrityunjaya Jaap',
      category: 'Dosh Nivaran & Special Pooja',
      imageUrl: 'https://images.unsplash.com/photo-1563245372-f21724e3856d?w=500',
      isPopular: true,
      duration: '1-3 Hour',
      durationBreakdown: 'Setup • 108 Rudra Jaap & healing Havan recitation',
      description: 'Sacred fire ritual and mantra chanting to invoke Lord Shiva for health, longevity, and healing.',
      spiritualSignificance: 'Conquers severe health afflictions and instills vitality.',
      inclusions: [
        'Senior Vedic Scholar',
        'Authentic Havan Herbs & Ghee Kit',
      ],
      chantingDetails: [
        'Maha Mrityunjaya Mantra (108 chants)',
        'Rudra Gayatri',
      ],
      standardPrice: 11000.0,
      samagriPrice: 2750.0,
      originalPrice: 16500.0,
      availability: 'Available Daily',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appConfigService.theme.backgroundColor,
      drawer: const AppSideDrawer(),
      extendBody: true,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _handlePullToRefresh,
                color: appConfigService.theme.primaryColor,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      ..._buildConfiguredSections(),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentPath: '/home'),
    );
  }

  List<Widget> _buildConfiguredSections() {
    final sections = appConfigService.enabledSections;
    if (sections.isEmpty) {
      return [
        _buildHeroSlideshowBanner(),
        const SizedBox(height: 14),
        _buildSixBoxServiceGrid(),
        const SizedBox(height: 8),
        _buildLifeProblemsBanner(),
        const SizedBox(height: 10),
        _buildUpcomingBookingBanner(
          _bookings.isNotEmpty ? _bookings.first : null,
        ),
        const SizedBox(height: 20),
        _buildCategoryMenuSection(),
        const SizedBox(height: 20),
        _buildEnhancedPanchangSection(),
        const SizedBox(height: 20),
        _buildRarestItemsSection(),
        const SizedBox(height: 20),
        _buildTrendingRitualsSection(),
        const SizedBox(height: 20),
        _buildBlogSection(),
        const SizedBox(height: 20),
        _buildTrustBadgesSection(),
      ];
    }

    final widgets = <Widget>[];
    for (final s in sections) {
      Widget? secWidget;
      double bottomSpacing = 20;

      switch (s.id) {
        case 'hero_slideshow':
          secWidget = _buildHeroSlideshowBanner();
          bottomSpacing = 14;
          break;
        case 'six_box_grid':
          secWidget = _buildSixBoxServiceGrid();
          bottomSpacing = 8;
          break;
        case 'life_problems':
          if (appConfigService.config.lifeProblemsBanner.enabled) {
            secWidget = _buildLifeProblemsBanner();
            bottomSpacing = 10;
          }
          break;
        case 'upcoming_booking':
          secWidget = _buildUpcomingBookingBanner(
            _bookings.isNotEmpty ? _bookings.first : null,
          );
          bottomSpacing = 20;
          break;
        case 'category_menu':
          secWidget = _buildCategoryMenuSection();
          bottomSpacing = 20;
          break;
        case 'panchang':
          secWidget = _buildEnhancedPanchangSection();
          bottomSpacing = 20;
          break;
        case 'rarest_items':
          secWidget = _buildRarestItemsSection();
          bottomSpacing = 20;
          break;
        case 'trending_rituals':
          secWidget = _buildTrendingRitualsSection();
          bottomSpacing = 20;
          break;
        case 'blog':
          secWidget = _buildBlogSection();
          bottomSpacing = 20;
          break;
        case 'trust_badges':
          secWidget = _buildTrustBadgesSection();
          bottomSpacing = 20;
          break;
      }

      if (secWidget != null) {
        widgets.add(secWidget);
        widgets.add(SizedBox(height: bottomSpacing));
      }
    }
    return widgets;
  }


  Widget _buildTopBar() {
    final isHindi = languageService.isHindi;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Builder(
            builder: (ctx) => GestureDetector(
              onTap: () => Scaffold.of(ctx).openDrawer(),
              child: const Icon(Icons.menu, size: 26, color: Color(0xFF5A4A3A)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 38,
                  height: 38,
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/sarvmangal_logo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: const Color(0xFFE65100),
                        child: const Icon(Icons.self_improvement, color: Colors.white, size: 22),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isHindi ? 'सर्व मंगल' : 'SERV MANGAL',
                        style: GoogleFonts.lato(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: const Color(0xFF2D1A00),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        isHindi ? 'वैदिक अनुष्ठान एवं ज्योतिष' : 'Vedic Rituals & Astrology',
                        style: GoogleFonts.lato(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFE65100),
                          letterSpacing: 0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            children: [
              // Language Switcher Pill Toggle
              GestureDetector(
                onTap: () {
                  languageService.toggleLanguage();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isHindi ? const Color(0xFFFFF3E0) : const Color(0xFFF3E7D3),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFE8920A),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.language, size: 14, color: Color(0xFFD97706)),
                      const SizedBox(width: 4),
                      Text(
                        isHindi ? 'हिंदी' : 'EN',
                        style: GoogleFonts.lato(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF3D2200),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => context.push('/notifications'),
                child: const Icon(
                  Icons.notifications_outlined,
                  size: 26,
                  color: Color(0xFFE8920A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 1. SLIDESHOW CAROUSEL WITH CTA BUTTON (DYNAMICALLY CONFIGURED VIA CMS)
  Widget _buildHeroSlideshowBanner() {
    final isHindi = languageService.isHindi;
    final slides = appConfigService.config.heroSlides.isNotEmpty
        ? appConfigService.config.heroSlides
        : AppUiConfig.defaultHeroSlides;

    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(35),
        topRight: Radius.circular(35),
      ),
      child: ClipPath(
        clipper: ArcClipShape(),
        child: Container(
          width: double.infinity,
          height: 290,
          color: const Color(0xFF2E1A11),
          child: Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: _pageController,
                onPageChanged: (idx) {
                  setState(() => _currentSlideIndex = idx);
                },
                itemCount: slides.length,
                itemBuilder: (context, index) {
                  final slide = slides[index];
                  final slideTitle = isHindi
                      ? (slide.titleHi.isNotEmpty ? slide.titleHi : slide.title)
                      : slide.title;
                  final slideSubtitle = isHindi
                      ? (slide.subtitleHi.isNotEmpty ? slide.subtitleHi : slide.subtitle)
                      : slide.subtitle;
                  final slideTag = isHindi
                      ? (slide.tagHi.isNotEmpty ? slide.tagHi : slide.tag)
                      : slide.tag;

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        slide.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF6B3A00), Color(0xFFB8860B)],
                            ),
                          ),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.85),
                              Colors.black.withValues(alpha: 0.30),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.55, 1.0],
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 45,
                        left: 24,
                        right: 24,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (slideTag.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: appConfigService.theme.accentColor,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  slideTag,
                                  style: GoogleFonts.lato(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            Text(
                              slideTitle,
                              style: GoogleFonts.lato(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                height: 1.2,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (slideSubtitle.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                slideSubtitle,
                                style: GoogleFonts.lato(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: 14),

                            // CTA BUTTON TO BOOK POOJA
                            NeumorphicButton(
                              text: isHindi ? 'पूजा बुक करें' : 'Book Pooja Now',
                              icon: Icons.auto_awesome,
                              height: 40,
                              onTap: () {
                                if (slide.actionType == 'SCREEN' && slide.actionTarget.startsWith('/')) {
                                  context.push(slide.actionTarget);
                                  return;
                                }

                                final slideMap = <String, String>{
                                  'poojaId': slide.actionTarget,
                                  'slug': slide.slug ?? '',
                                  'title': slide.title,
                                  'tag': slide.tag,
                                };
                                final match = CarouselPoojaMapper.findPoojaForSlide(
                                  slideMap,
                                  _trendingRituals,
                                );
                                if (match != null) {
                                  showPoojaDetailBottomSheet(context, match);
                                } else {
                                  _showBookPoojaTypeDialog(context);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),

              // CAROUSEL INDICATOR DOTS
              Positioned(
                bottom: 25,
                left: 24,
                child: Row(
                  children: List.generate(slides.length, (idx) {
                    final isActive = _currentSlideIndex == idx;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.only(right: 6),
                      width: isActive ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isActive ? appConfigService.theme.accentColor : Colors.white.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBookPoojaTypeDialog(BuildContext context) {
    final isHindi = languageService.isHindi;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: const Color(0xFFFFFDF8),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE65100).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.temple_hindu, color: Color(0xFFE65100), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isHindi ? 'पूजा का माध्यम चुनें' : 'Select Pooja Format',
                          style: GoogleFonts.lato(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF3D2200),
                          ),
                        ),
                        Text(
                          isHindi ? 'सर्व मंगल वैदिक सेवाएं' : 'SERV MANGAL Vedic Services',
                          style: GoogleFonts.lato(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFE65100),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF8A7060), size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                isHindi
                    ? 'कृपया चुनें कि आप पूजा अपने स्थान पर कराना चाहते हैं या लाइव ई-पूजा:'
                    : 'Choose whether you want the Vedic ritual performed in-person at your place or live online via Video Call:',
                style: GoogleFonts.lato(fontSize: 13, color: const Color(0xFF5A4A3A), height: 1.35),
              ),
              const SizedBox(height: 18),

              // Option 1: Offline Pooja
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/book?mode=offline');
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE8D5A3), width: 1.4),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE65100).withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.home_work_rounded, color: Color(0xFFE65100), size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              runSpacing: 2,
                              children: [
                                Text(
                                  isHindi ? 'ऑफलाइन पूजा' : 'Offline Pooja',
                                  style: GoogleFonts.lato(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF3D2200),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE65100).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isHindi ? 'घर / कार्यालय' : 'Home / Office',
                                    style: GoogleFonts.lato(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFE65100),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isHindi
                                  ? 'पंडित जी आपके घर आकर अनुष्ठान संपन्न करेंगे। सामग्री चयन व पंडित चयन की पूरी सुविधा।'
                                  : 'Acharyas visit your address. Choose Samagri inclusion, auto/manual Pandit allocation.',
                              style: GoogleFonts.lato(
                                fontSize: 11.5,
                                color: const Color(0xFF7A604D),
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_ios, size: 15, color: Color(0xFFE65100)),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Option 2: Online Pooja
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/book?mode=online');
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFF8EE), Color(0xFFFFF0DC)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE65100).withValues(alpha: 0.35), width: 1.4),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE65100).withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE65100),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              runSpacing: 2,
                              children: [
                                Text(
                                  isHindi ? 'ऑनलाइन पूजा' : 'Online Pooja',
                                  style: GoogleFonts.lato(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF3D2200),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF16A34A),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isHindi ? 'लाइव वीडियो' : 'LIVE VIDEO',
                                    style: GoogleFonts.lato(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isHindi
                                  ? 'लाइव वीडियो कॉल पर संकल्प सहित ई-पूजा। मंदिर गर्भगृह सामग्री किट स्वतः शामिल।'
                                  : 'HD Live Stream via Google Meet/Zoom with personalized Gotra Sankalp. Samagri pre-included.',
                              style: GoogleFonts.lato(
                                fontSize: 11.5,
                                color: const Color(0xFF7A604D),
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_ios, size: 15, color: Color(0xFFE65100)),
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



  IconData _mapServiceIcon(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'menu_book':
      case 'book':
        return Icons.menu_book;
      case 'phone_in_talk':
      case 'call':
      case 'support_agent_rounded':
        return Icons.support_agent_rounded;
      case 'auto_graph':
      case 'kundli':
        return Icons.auto_graph;
      case 'local_florist':
      case 'flower':
        return Icons.local_florist;
      case 'flash_on':
      case 'instant':
      case 'bolt':
        return Icons.flash_on;
      case 'temple_hindu':
      case 'temple':
        return Icons.temple_hindu;
      case 'explore':
      case 'gps':
      case 'location_on':
        return Icons.explore;
      default:
        return Icons.auto_awesome;
    }
  }

  String _mapServiceImage(String serviceId) {
    final sId = serviceId.toLowerCase();
    if (sId.contains('pooja')) {
      return 'https://images.unsplash.com/photo-1605152276897-4f618f831968?w=300&q=80';
    } else if (sId.contains('consultation')) {
      return 'https://images.unsplash.com/photo-1582510003544-4d00b7f74220?w=300&q=80';
    } else if (sId.contains('kundli') || sId.contains('patrika')) {
      return 'https://images.unsplash.com/photo-1532012197267-da84d127e765?w=300&q=80';
    } else if (sId.contains('phool') || sId.contains('samagri') || sId.contains('mala')) {
      return 'https://images.unsplash.com/photo-1567684014761-b65e2e59b9eb?w=300&q=80';
    } else if (sId.contains('delivery') || sId.contains('instant')) {
      return 'https://images.unsplash.com/photo-1596704017254-9b121068fb31?w=300&q=80';
    } else if (sId.contains('temple')) {
      return 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?w=300&q=80';
    }
    return 'https://images.unsplash.com/photo-1605152276897-4f618f831968?w=300&q=80';
  }

  VoidCallback _buildServiceAction(AppServiceGridItem item) {
    return () {
      final target = item.target;
      if (target == '/pooja-flow' || target == '/pooja' || item.id.contains('pooja')) {
        _showBookPoojaTypeDialog(context);
      } else if (target == '/consultation-flow' || target == '/consultation' || item.id.contains('consultation')) {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => const ConsultationFlowModal(),
        );
      } else if (target == '/kundli-flow' || target == '/kundli') {
        context.push('/kundli');
      } else if (target == '/phool-mala' || target == '/mala') {
        context.push('/phool-mala');
      } else if (target == '/shop' || target == '/store') {
        context.go('/shop');
      } else if (target == '/nearest-temple' || target == '/temple') {
        context.push('/nearest-temple');
      } else if (target == '/live-tracking' || target == '/tracking') {
        context.push('/live-tracking');
      } else if (target.startsWith('/')) {
        context.push(target);
      }
    };
  }

  // 2. SIX BOX GRID WITH REAL IMAGES & BILINGUAL SUPPORT (DYNAMICALLY CONFIGURED VIA CMS)
  Widget _buildSixBoxServiceGrid() {
    final isHindi = languageService.isHindi;
    final enabledServices = appConfigService.config.serviceGrid.where((s) => s.enabled).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    final services = enabledServices.isNotEmpty ? enabledServices : AppUiConfig.defaultServiceGrid;

    final sectionCfg = appConfigService.config.sections.firstWhere(
      (s) => s.id == 'six_box_grid',
      orElse: () => const AppSectionConfig(
        id: 'six_box_grid',
        title: 'VEDIC SERVICES & STORE',
        titleHi: 'वैदिक सेवाएं एवं स्टोर',
      ),
    );
    final headerTitle = isHindi ? sectionCfg.titleHi : sectionCfg.title;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            headerTitle.toUpperCase(),
            style: GoogleFonts.lato(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: appConfigService.theme.accentColor,
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: services.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.98,
            ),
            itemBuilder: (context, index) {
              final item = services[index];
              final label = isHindi ? (item.titleHi.isNotEmpty ? item.titleHi : item.title) : item.title;
              final sublabel = isHindi ? (item.subtitleHi.isNotEmpty ? item.subtitleHi : item.subtitle) : item.subtitle;
              final badge = isHindi ? (item.badgeHi ?? item.badge ?? '') : (item.badge ?? '');
              final iconData = _mapServiceIcon(item.icon);
              final imageUrl = _mapServiceImage(item.id);
              final brandColor = appConfigService.theme.primaryColor;

              return GestureDetector(
                onTap: _buildServiceAction(item),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFE8D5A3).withValues(alpha: 0.5),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: brandColor.withValues(alpha: 0.35),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    color: brandColor.withValues(alpha: 0.12),
                                    child: Icon(
                                      iconData,
                                      color: brandColor,
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              label,
                              style: GoogleFonts.lato(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF3D2200),
                                height: 1.15,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              softWrap: true,
                            ),
                            if (sublabel.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                sublabel,
                                style: GoogleFonts.lato(
                                  fontSize: 9.5,
                                  color: const Color(0xFF8A7060),
                                  height: 1.15,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                softWrap: true,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (badge.isNotEmpty)
                        Positioned(
                          top: 5,
                          right: 5,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: appConfigService.theme.accentColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              badge,
                              style: GoogleFonts.lato(
                                fontSize: 7.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // Horizontal Banner: "Life Problems?" with Green "FREE" Tag & CTA (DYNAMIC VIA CMS)
  Widget _buildLifeProblemsBanner() {
    final isHindi = languageService.isHindi;
    final banner = appConfigService.config.lifeProblemsBanner;
    final title = isHindi ? (banner.titleHi.isNotEmpty ? banner.titleHi : banner.title) : banner.title;
    final subtitle = isHindi ? (banner.subtitleHi.isNotEmpty ? banner.subtitleHi : banner.subtitle) : banner.subtitle;
    final buttonText = isHindi ? (banner.buttonTextHi.isNotEmpty ? banner.buttonTextHi : banner.buttonText) : banner.buttonText;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFFFFF9F0),
              Color(0xFFFFF3E2),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFF3DFBF),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE8920A).withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF16A34A),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isHindi ? 'मुफ्त' : 'FREE',
                          style: GoogleFonts.lato(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          title,
                          style: GoogleFonts.lato(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF3D2200),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: GoogleFonts.lato(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF7A604D),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            NeumorphicButton(
              text: buttonText,
              icon: Icons.arrow_forward_rounded,
              height: 38,
              borderRadius: 14,
              onTap: () {
                final target = banner.target;
                if (target == '/chat' || target == '/pandit-chat') {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => const PanditChatModal(),
                  );
                } else if (target == '/consultation-flow' || target == '/consultation') {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => const ConsultationFlowModal(),
                  );
                } else if (target.startsWith('/')) {
                  context.push(target);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // 3. ROUND PRODUCT CATEGORIES (FIXED SUBTEXT SIZING & FULL VISIBILITY)
  Widget _buildCategoryMenuSection() {
    final isHindi = languageService.isHindi;
    final categories = [
      {
        'title': isHindi ? 'पूजा किट' : 'Pooja Kits',
        'sub': isHindi ? 'संपूर्ण सामग्री' : 'Complete Kits',
        'image': 'https://images.unsplash.com/photo-1596704017254-9b121068fb31?w=200&q=80',
        'icon': Icons.inventory_2_outlined,
        'route': '/shop?category=hawan',
      },
      {
        'title': isHindi ? 'पूजा सामग्री' : 'Accessories',
        'sub': isHindi ? 'रुद्राक्ष माला' : 'Rudraksha Mala',
        'image': 'https://images.unsplash.com/photo-1596567189078-43bb229ccde9?w=200&q=80',
        'icon': Icons.spa_outlined,
        'route': '/shop?category=accessories',
      },
      {
        'title': isHindi ? 'आवश्यक वस्तुएं' : 'Essentials',
        'sub': isHindi ? 'घी एवं धूप' : 'Ghee & Dhoop',
        'image': 'https://images.unsplash.com/photo-1605152276897-4f618f831968?w=200&q=80',
        'icon': Icons.local_fire_department_outlined,
        'route': '/shop?category=essentials',
      },
      {
        'title': isHindi ? 'मूर्ति एवं यंत्र' : 'Idols & Yantras',
        'sub': isHindi ? 'पीतल मूर्तियां' : 'Brass Statues',
        'image': 'https://images.unsplash.com/photo-1582510003544-4d00b7f74220?w=200&q=80',
        'icon': Icons.temple_hindu_outlined,
        'route': '/shop?category=special',
      },
      {
        'title': isHindi ? 'ताजा पुष्प' : 'Fresh Flowers',
        'sub': isHindi ? 'माला एवं पत्र' : 'Fresh Garlands',
        'image': 'https://images.unsplash.com/photo-1567684014761-b65e2e59b9eb?w=200&q=80',
        'icon': Icons.local_florist_outlined,
        'route': '/phool-mala',
      },
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isHindi ? 'उत्पाद श्रेणियां' : 'PRODUCT CATEGORIES',
                style: GoogleFonts.lato(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: const Color(0xFFE8920A),
                ),
              ),
              GestureDetector(
                onTap: () => context.go('/shop'),
                child: Text(
                  isHindi ? 'सभी देखें >' : 'Explore All >',
                  style: GoogleFonts.lato(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFD97706),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: categories.map((cat) {
                final String imageUrl = cat['image'] as String;
                return GestureDetector(
                  onTap: () => context.go(cat['route'] as String),
                  child: Container(
                    width: 82,
                    margin: const EdgeInsets.only(right: 12),
                    child: Column(
                      children: [
                        // Round Circular Avatar Card
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(
                              color: const Color(0xFFE8920A).withValues(alpha: 0.35),
                              width: 1.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.07),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                color: const Color(0xFFFFF3E0),
                                child: Icon(
                                  cat['icon'] as IconData,
                                  color: const Color(0xFFF18C16),
                                  size: 26,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          cat['title'] as String,
                          style: GoogleFonts.lato(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF3D2200),
                            height: 1.15,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          softWrap: true,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          cat['sub'] as String,
                          style: GoogleFonts.lato(
                            fontSize: 9,
                            color: const Color(0xFF8A7060),
                            height: 1.15,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          softWrap: true,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // 4. ENHANCED TODAY'S PANCHANG WITH RICH DETAILS & CALENDAR LINK
  Widget _buildEnhancedPanchangSection() {
    final isHindi = languageService.isHindi;
    final now = DateTime.now();
    const weekdaysEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const weekdaysHi = ['सोमवार', 'मंगलवार', 'बुधवार', 'गुरुवार', 'शुक्रवार', 'शनिवार', 'रविवार'];
    const monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const monthsHi = ['जनवरी', 'फ़रवरी', 'मार्च', 'अप्रैल', 'मई', 'जून', 'जुलाई', 'अगस्त', 'सितंबर', 'अक्टूबर', 'नवंबर', 'दिसंबर'];

    final formattedDate = isHindi
        ? '${weekdaysHi[now.weekday - 1]}, ${now.day} ${monthsHi[now.month - 1]} ${now.year}'
        : '${weekdaysEn[now.weekday - 1]}, ${now.day} ${monthsEn[now.month - 1]} ${now.year}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isHindi ? "आज का वैदिक पंचांग" : "TODAY'S VEDIC PANCHANG",
                style: GoogleFonts.lato(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: const Color(0xFFE8920A),
                ),
              ),
              GestureDetector(
                onTap: () => context.go('/panchang'),
                child: Text(
                  isHindi ? 'संपूर्ण कैलेंडर >' : 'Full Calendar >',
                  style: GoogleFonts.lato(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFD97706),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.07),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.wb_sunny, color: Color(0xFFF18C16), size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  formattedDate,
                                  style: GoogleFonts.lato(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF3D2200),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  isHindi ? 'दैनिक वैदिक पंचांग • भारत' : 'Daily Vedic Panchang • India',
                                  style: GoogleFonts.lato(
                                    fontSize: 11,
                                    color: const Color(0xFF8A7060),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE082),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isHindi ? 'शुभ समय' : 'AUSPICIOUS',
                        style: GoogleFonts.lato(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF3D2200),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(color: Color(0xFFFAF0DC), height: 1),
                const SizedBox(height: 14),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildPanchangMiniMetric(isHindi ? 'सूर्योदय' : 'Sunrise', '06:18 AM', Icons.wb_sunny_outlined),
                    _buildPanchangMiniMetric(isHindi ? 'सूर्यास्त' : 'Sunset', '06:26 PM', Icons.wb_twilight),
                    _buildPanchangMiniMetric(isHindi ? 'नक्षत्र' : 'Nakshatra', isHindi ? 'पुष्य' : 'Pushya', Icons.auto_awesome),
                    _buildPanchangMiniMetric(isHindi ? 'अभिजीत' : 'Abhijit', '11:54 AM', Icons.check_circle_outline),
                  ],
                ),

                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: OutlinedButton.icon(
                    onPressed: () => context.go('/panchang'),
                    icon: const Icon(Icons.calendar_month, size: 16),
                    label: Text(
                      isHindi ? 'विस्तृत पंचांग और कैलेंडर देखें' : 'View Detailed Panchang & Calendar',
                      style: GoogleFonts.lato(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFF18C16),
                      side: const BorderSide(color: Color(0xFFF18C16)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanchangMiniMetric(String label, String val, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 18, color: const Color(0xFFF18C16)),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.lato(fontSize: 10, color: const Color(0xFF8A7060)),
        ),
        Text(
          val,
          style: GoogleFonts.lato(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF3D2200),
          ),
        ),
      ],
    );
  }

  // 5. RAREST SACRED ARTIFACTS WITH AUTO SLIDE
  Widget _buildRarestItemsSection() {
    final rareItems = [
      {
        'name': 'Nepal Ek Mukhi Rudraksha',
        'price': 5001.0,
        'originalPrice': 8000.0,
        'description': 'Sourced from Nepal, certified authentic. Invokes immense focus and divine blessings.',
        'badge': 'RAREST',
        'image': 'https://images.unsplash.com/photo-1590073844006-33379778ae09?w=400&q=80',
      },
      {
        'name': 'Parad Shivling (Mercury)',
        'price': 3500.0,
        'originalPrice': 5500.0,
        'description': 'Pure mercury Shivling. Ideal for removing Vastu doshas & bringing peace.',
        'badge': 'LIMITED',
        'image': 'https://images.unsplash.com/photo-1609130767012-004463453a4c?w=400&q=80',
      },
      {
        'name': 'Siddh Sphatik Mala',
        'price': 1250.0,
        'originalPrice': 2200.0,
        'description': '108+1 beads pure crystal mala for Japa, healing & calm meditation.',
        'badge': 'SACRED',
        'image': 'https://images.unsplash.com/photo-1596567189078-43bb229ccde9?w=400&q=80',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'RAREST SACRED ARTIFACTS',
                style: GoogleFonts.lato(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: const Color(0xFFE8920A),
                ),
              ),
              GestureDetector(
                onTap: () => context.go('/shop'),
                child: Text(
                  'View Shop >',
                  style: GoogleFonts.lato(
                    color: const Color(0xFFD97706),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 195,
          child: PageView.builder(
            controller: _rarestPageController,
            itemCount: rareItems.length,
            onPageChanged: (index) {
              setState(() {
                _currentRarestIndex = index;
              });
            },
            itemBuilder: (context, index) {
              final item = rareItems[index];
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 6),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFE8D5A3).withValues(alpha: 0.5),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        item['image'] as String,
                        width: 100,
                        height: 170,
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => Container(
                          width: 100,
                          color: const Color(0xFFFFF3E0),
                          child: const Icon(Icons.spa, color: Color(0xFFD97706), size: 32),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF3E0),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFFFFD199)),
                                ),
                                child: Text(
                                  item['badge'] as String,
                                  style: GoogleFonts.lato(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFFD97706),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item['name'] as String,
                                style: GoogleFonts.lato(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF3D2200),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item['description'] as String,
                                style: GoogleFonts.lato(
                                  fontSize: 10.5,
                                  color: const Color(0xFF8A7060),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '₹${(item['price'] as double).toInt()}',
                                    style: GoogleFonts.lato(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFFD97706),
                                    ),
                                  ),
                                  Text(
                                    '₹${(item['originalPrice'] as double).toInt()}',
                                    style: GoogleFonts.lato(
                                      fontSize: 10,
                                      color: Colors.grey,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                ],
                              ),
                              ElevatedButton(
                                onPressed: () => context.go('/shop'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFE8920A),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  elevation: 0,
                                ),
                                child: Text(
                                  'Buy Now',
                                  style: GoogleFonts.lato(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        // Indicator Dots for Rarest sacred artifacts auto slide
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            rareItems.length,
            (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _currentRarestIndex == index ? 16 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: _currentRarestIndex == index
                    ? const Color(0xFFE8920A)
                    : const Color(0xFFE8D5A3),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTrendingRitualsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TRENDING RITUALS',
                style: GoogleFonts.lato(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: const Color(0xFFE8920A),
                ),
              ),
              GestureDetector(
                onTap: () => context.go('/book'),
                child: Text(
                  'View All >',
                  style: GoogleFonts.lato(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFD97706),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._trendingRituals.map((ritual) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildTrendingRitualCard(ritual),
              )),
        ],
      ),
    );
  }

  Widget _buildTrendingRitualCard(PoojaDetail detail) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  detail.imageUrl,
                  width: 90,
                  height: 90,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 90,
                    height: 90,
                    color: const Color(0xFFFFF3E0),
                    child: const Icon(
                      Icons.temple_hindu,
                      color: Color(0xFFD97706),
                      size: 36,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            detail.title,
                            style: GoogleFonts.lato(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF2D1A00),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (detail.isPopular)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFE082),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'POPULAR',
                              style: GoogleFonts.lato(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF3D2200),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${detail.duration} • ₹${detail.totalPrice.toInt()}',
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFD97706),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detail.description,
                      style: GoogleFonts.lato(
                        fontSize: 11.5,
                        color: const Color(0xFF8A7060),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    showPoojaDetailBottomSheet(context, detail);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFAF6EE),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: const Color(0xFFD97706).withValues(alpha: 0.4),
                      ),
                    ),
                    minimumSize: const Size(0, 38),
                    elevation: 0,
                  ),
                  child: Text(
                    'View Details',
                    style: GoogleFonts.lato(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFD97706),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    context.push('/book-flow', extra: detail);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD97706),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    minimumSize: const Size(0, 38),
                    elevation: 0,
                  ),
                  child: Text(
                    'Book Now',
                    style: GoogleFonts.lato(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 5. SPIRITUAL BLOG SECTION
  Widget _buildBlogSection() {
    final blogs = [
      {
        'title': 'Vedic Significance of Griha Pravesh & Vastu Shanti',
        'readTime': '5 min read',
        'category': 'Vastu Shastra',
        'image': 'https://images.unsplash.com/photo-1621252179027-94459d278660?w=400',
      },
      {
        'title': 'How to Perform Daily Nitya Pooja at Home Correctly',
        'readTime': '4 min read',
        'category': 'Daily Rituals',
        'image': 'https://images.unsplash.com/photo-1605152276897-4f618f831968?w=400',
      },
      {
        'title': 'Spiritual Benefits of Navgraha Shanti & Planetary Remedies',
        'readTime': '6 min read',
        'category': 'Astrology',
        'image': 'https://images.unsplash.com/photo-1604882737079-7dc3df3e09ac?w=400',
      },
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SPIRITUAL WISDOM & ARTICLES',
            style: GoogleFonts.lato(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: const Color(0xFFE8920A),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: blogs.map((blog) {
                return Container(
                  width: 220,
                  margin: const EdgeInsets.only(right: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                        child: Image.network(
                          blog['image']!,
                          height: 110,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  blog['category']!,
                                  style: GoogleFonts.lato(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFF18C16),
                                  ),
                                ),
                                Text(
                                  blog['readTime']!,
                                  style: GoogleFonts.lato(
                                    fontSize: 10,
                                    color: const Color(0xFF8A7060),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              blog['title']!,
                              style: GoogleFonts.lato(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF3D2200),
                                height: 1.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // 5. THREE TRUST LOGOS/BADGES
  Widget _buildTrustBadgesSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8D5A3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildTrustBadgeItem(
            icon: Icons.workspace_premium,
            title: 'Trusted Vedic\nAcharyas',
            sub: 'Certified 10+ Yrs Exp',
          ),
          Container(width: 1, height: 40, color: const Color(0xFFE8D5A3)),
          _buildTrustBadgeItem(
            icon: Icons.support_agent,
            title: '24*7 Customer\nSupport',
            sub: 'Dedicated Helpline',
          ),
          Container(width: 1, height: 40, color: const Color(0xFFE8D5A3)),
          _buildTrustBadgeItem(
            icon: Icons.verified_user_outlined,
            title: 'Transparent\nPricing',
            sub: 'Zero Hidden Costs',
          ),
        ],
      ),
    );
  }

  Widget _buildTrustBadgeItem({
    required IconData icon,
    required String title,
    required String sub,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            color: Color(0xFFFFF3E0),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: const Color(0xFFF18C16), size: 22),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: GoogleFonts.lato(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF3D2200),
            height: 1.2,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          sub,
          style: GoogleFonts.lato(
            fontSize: 9,
            color: const Color(0xFF8A7060),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildUpcomingBookingBanner(Map<String, dynamic>? booking) {
    final b = booking ?? {
      'poojaTitle': 'Satyanarayan Katha with Havan',
      'panditName': 'Pt. Rameshwar Sharma',
      'timeSlot': 'Tomorrow • 09:30 AM',
    };
    return GestureDetector(
      onTap: () => context.push('/tracking'),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFD97706), Color(0xFFB45309)],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFD97706).withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.live_tv, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'BOOKED POOJA',
                          style: GoogleFonts.lato(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _getCountdownString(),
                          style: GoogleFonts.lato(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white70,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    b['pooja']?['title'] ?? b['poojaTitle'] ?? 'Vedic Pooja',
                    style: GoogleFonts.lato(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${b['pandit']?['name'] ?? b['panditName'] ?? 'Auto-Allocated Acharya'} • ${b['timeSlot'] ?? '09:30 AM'}',
                    style: GoogleFonts.lato(
                      fontSize: 10.5,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Track',
                    style: GoogleFonts.lato(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFB45309),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.arrow_forward_ios, size: 10, color: Color(0xFFB45309)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
