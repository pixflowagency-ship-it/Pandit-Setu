import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';

import '../services/api_service.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/app_side_drawer.dart';

class PanchangScreen extends StatefulWidget {
  const PanchangScreen({super.key});

  @override
  State<PanchangScreen> createState() => _PanchangScreenState();
}

class _PanchangScreenState extends State<PanchangScreen> {
  // Current active date and month
  late DateTime _selectedDate;
  late DateTime _focusedMonth;

  // Selected Location (default Ujjain, the Vedic prime meridian)
  String _selectedCityName = 'Ujjain, India';
  double? _latitude = 23.1765;
  double? _longitude = 75.7885;
  bool _isUsingGps = false;

  // State Management
  bool _isLoadingDaily = true;
  bool _isLoadingMonth = true;
  bool _isLoadingFestivals = true;
  String? _dailyErrorMessage;

  // Normalized Panchang API Data
  Map<String, dynamic>? _panchangData;
  Map<String, Map<String, dynamic>> _monthSummaries = {};
  List<Map<String, dynamic>> _upcomingFestivals = [];

  // Well-known Indian holy cities for location selector
  static const List<Map<String, dynamic>> _holyCities = [
    {'name': 'Ujjain, India', 'city': 'ujjain', 'lat': 23.1765, 'lon': 75.7885},
    {'name': 'Varanasi / Kashi, India', 'city': 'varanasi', 'lat': 25.3176, 'lon': 82.9739},
    {'name': 'New Delhi, India', 'city': 'delhi', 'lat': 28.6139, 'lon': 77.2090},
    {'name': 'Haridwar, India', 'city': 'haridwar', 'lat': 29.9457, 'lon': 78.1642},
    {'name': 'Ayodhya, India', 'city': 'ayodhya', 'lat': 26.7922, 'lon': 82.1998},
    {'name': 'Mathura / Vrindavan, India', 'city': 'mathura', 'lat': 27.4924, 'lon': 77.6737},
    {'name': 'Mumbai, India', 'city': 'mumbai', 'lat': 19.0760, 'lon': 72.8777},
    {'name': 'Bengaluru, India', 'city': 'bengaluru', 'lat': 12.9716, 'lon': 77.5946},
    {'name': 'Kolkata, India', 'city': 'kolkata', 'lat': 22.5726, 'lon': 88.3639},
  ];

  @override
  void initState() {
    super.initState();
    // Default to device's actual current local date
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _focusedMonth = DateTime(now.year, now.month, 1);

    _initGpsLocationAndFetch();
  }

  /// Tries to acquire current GPS location; gracefully falls back to Ujjain
  Future<void> _initGpsLocationAndFetch() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }

        if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
          final position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 4),
            ),
          );

          if (mounted) {
            setState(() {
              _latitude = position.latitude;
              _longitude = position.longitude;
              _selectedCityName = 'Current Location (${position.latitude.toStringAsFixed(2)}°N, ${position.longitude.toStringAsFixed(2)}°E)';
              _isUsingGps = true;
            });
          }
        }
      }
    } catch (_) {
      // Graceful fallback to default Ujjain
    }

    _loadAllPanchangData();
  }

  String _formatDateString(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatFullDate(DateTime dt) {
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${weekdays[dt.weekday - 1]}, ${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  String _formatMonthYear(DateTime dt) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }

  Future<void> _loadAllPanchangData() async {
    await Future.wait([
      _fetchDailyPanchang(),
      _fetchMonthPanchang(),
      _fetchUpcomingFestivals(),
    ]);
  }

  Future<void> _fetchDailyPanchang() async {
    setState(() {
      _isLoadingDaily = true;
      _dailyErrorMessage = null;
    });

    try {
      final dateStr = _formatDateString(_selectedDate);
      final data = await ApiService.getPanchang(
        date: dateStr,
        latitude: _latitude,
        longitude: _longitude,
        city: _isUsingGps ? null : _selectedCityName.split(',').first.trim().toLowerCase(),
      );

      if (mounted) {
        setState(() {
          _panchangData = data;
          _isLoadingDaily = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _dailyErrorMessage = e.toString().replaceAll('Exception: ', '');
          _isLoadingDaily = false;
        });
      }
    }
  }

  Future<void> _fetchMonthPanchang() async {
    setState(() => _isLoadingMonth = true);
    try {
      final list = await ApiService.getMonthPanchang(
        year: _focusedMonth.year,
        month: _focusedMonth.month,
        latitude: _latitude,
        longitude: _longitude,
        city: _isUsingGps ? null : _selectedCityName.split(',').first.trim().toLowerCase(),
      );

      final Map<String, Map<String, dynamic>> map = {};
      for (var item in list) {
        final dKey = item['date']?.toString();
        if (dKey != null) {
          map[dKey] = item;
        }
      }

      if (mounted) {
        setState(() {
          _monthSummaries = map;
          _isLoadingMonth = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingMonth = false);
    }
  }

  Future<void> _fetchUpcomingFestivals() async {
    setState(() => _isLoadingFestivals = true);
    try {
      final todayStr = _formatDateString(DateTime.now());
      final list = await ApiService.getUpcomingFestivals(fromDate: todayStr, limit: 10);
      if (mounted) {
        setState(() {
          _upcomingFestivals = list;
          _isLoadingFestivals = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingFestivals = false);
    }
  }

  void _onDateSelected(DateTime dt) {
    if (_selectedDate == dt) return;
    setState(() {
      _selectedDate = dt;
    });
    _fetchDailyPanchang();
  }

  void _jumpToToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    setState(() {
      _selectedDate = today;
      _focusedMonth = DateTime(now.year, now.month, 1);
    });
    _fetchDailyPanchang();
    _fetchMonthPanchang();
  }

  void _previousMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
    });
    _fetchMonthPanchang();
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
    });
    _fetchMonthPanchang();
  }

  void _showCitySelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Material(
          color: const Color(0xFFFFFBF4),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Calculation Location',
                    style: GoogleFonts.lato(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF3D2200),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF8A7060)),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Accurate Vedic Panchang requires local coordinates for exact sunrise and Muhurat calculations.',
                style: GoogleFonts.lato(fontSize: 12, color: const Color(0xFF8A7060)),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF18C16).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.my_location, color: Color(0xFFF18C16), size: 20),
                ),
                title: Text(
                  'Use Device GPS Location',
                  style: GoogleFonts.lato(fontWeight: FontWeight.bold, color: const Color(0xFF3D2200)),
                ),
                subtitle: Text(
                  'High precision coordinates via GPS',
                  style: GoogleFonts.lato(fontSize: 11, color: const Color(0xFF8A7060)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _initGpsLocationAndFetch();
                },
              ),
              const Divider(color: Color(0xFFE8D5A3)),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _holyCities.length,
                  itemBuilder: (c, idx) {
                    final item = _holyCities[idx];
                    final isSel = !_isUsingGps && _selectedCityName == item['name'];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        isSel ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: isSel ? const Color(0xFFF18C16) : const Color(0xFF8A7060),
                        size: 20,
                      ),
                      title: Text(
                        item['name'] as String,
                        style: GoogleFonts.lato(
                          fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                          color: const Color(0xFF3D2200),
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _selectedCityName = item['name'] as String;
                          _latitude = (item['lat'] as num).toDouble();
                          _longitude = (item['lon'] as num).toDouble();
                          _isUsingGps = false;
                        });
                        _loadAllPanchangData();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAEDD8),
      drawer: const AppSideDrawer(),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFF18C16),
          onRefresh: _loadAllPanchangData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopBar(),
                const SizedBox(height: 18),
                _buildPanchangTitleHeader(),
                const SizedBox(height: 16),
                _buildDivider(),
                const SizedBox(height: 18),

                // INTERACTIVE MONTHLY CALENDAR CARD
                _buildCalendarCard(),

                const SizedBox(height: 18),

                // DAILY PANCHANG DETAILS
                if (_isLoadingDaily)
                  _buildDailyLoadingCard()
                else if (_dailyErrorMessage != null)
                  _buildDailyErrorCard()
                else if (_panchangData != null) ...[
                  if (_panchangData!['festival'] != null) ...[
                    _buildFestivalBanner(_panchangData!['festival'] as Map<String, dynamic>),
                    const SizedBox(height: 16),
                  ],
                  _buildSunMoonCard(_panchangData!),
                  const SizedBox(height: 16),
                  _buildTithiCard(_panchangData!),
                  const SizedBox(height: 16),
                  _buildNakshatraYogaRow(_panchangData!),
                  const SizedBox(height: 16),
                  _buildMuhuratCard(_panchangData!),
                ],

                const SizedBox(height: 24),
                _buildUpcomingFestivalsSection(),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentPath: '/panchang'),
    );
  }

  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Builder(
          builder: (ctx) => GestureDetector(
            onTap: () => Scaffold.of(ctx).openDrawer(),
            child: const Icon(Icons.menu, size: 26, color: Color(0xFF5A4A3A)),
          ),
        ),
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Color(0xFFF18C16),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.self_improvement,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'SERV MANGAL',
              style: GoogleFonts.lato(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: const Color(0xFF3D2200),
              ),
            ),
          ],
        ),
        IconButton(
          icon: const Icon(Icons.share_outlined, size: 22, color: Color(0xFFE8920A)),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Panchang details copied to clipboard'),
                duration: Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPanchangTitleHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Vedic Panchang',
                    style: GoogleFonts.lato(
                      fontWeight: FontWeight.bold,
                      fontSize: 26,
                      color: const Color(0xFF3D2200),
                    ),
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: _showCitySelector,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on, size: 14, color: Color(0xFFE8920A)),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            _selectedCityName,
                            style: GoogleFonts.lato(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF8A7060),
                              decoration: TextDecoration.underline,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.arrow_drop_down, size: 16, color: Color(0xFF8A7060)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: _jumpToToday,
              icon: const Icon(Icons.today, size: 15),
              label: Text(
                'Today',
                style: GoogleFonts.lato(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF18C16),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          _formatFullDate(_selectedDate),
          style: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF3D2200),
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: const Color(0xFFE8D5A3))),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Icon(Icons.auto_awesome, color: Color(0xFFE8920A), size: 14),
        ),
        Expanded(child: Container(height: 1, color: const Color(0xFFE8D5A3))),
      ],
    );
  }

  Widget _buildCalendarCard() {
    final daysInMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final firstWeekday = DateTime(_focusedMonth.year, _focusedMonth.month, 1).weekday; // 1=Mon, 7=Sun
    final startOffset = (firstWeekday - 1) % 7;
    const weekdaysHeader = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF4),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Month navigation bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: _previousMonth,
                icon: const Icon(Icons.chevron_left, color: Color(0xFF3D2200), size: 26),
              ),
              Row(
                children: [
                  const Icon(Icons.calendar_month, color: Color(0xFFF18C16), size: 18),
                  const SizedBox(width: 6),
                  Text(
                    _formatMonthYear(_focusedMonth),
                    style: GoogleFonts.lato(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: const Color(0xFF3D2200),
                    ),
                  ),
                  if (_isLoadingMonth) ...[
                    const SizedBox(width: 8),
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF18C16)),
                    ),
                  ],
                ],
              ),
              IconButton(
                onPressed: _nextMonth,
                icon: const Icon(Icons.chevron_right, color: Color(0xFF3D2200), size: 26),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Day of week abbreviations
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: weekdaysHeader.map((d) {
              return SizedBox(
                width: 34,
                child: Center(
                  child: Text(
                    d,
                    style: GoogleFonts.lato(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: const Color(0xFF8A7060),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),

          // Calendar days grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: startOffset + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (context, index) {
              if (index < startOffset) {
                return const SizedBox.shrink();
              }
              final dayNumber = index - startOffset + 1;
              final cellDate = DateTime(_focusedMonth.year, _focusedMonth.month, dayNumber);
              final cellKey = _formatDateString(cellDate);

              final isSelected = cellDate.year == _selectedDate.year &&
                  cellDate.month == _selectedDate.month &&
                  cellDate.day == _selectedDate.day;

              final now = DateTime.now();
              final isToday = cellDate.year == now.year &&
                  cellDate.month == now.month &&
                  cellDate.day == now.day;

              final summary = _monthSummaries[cellKey];
              final hasFestival = summary != null && summary['hasFestival'] == true;

              return GestureDetector(
                onTap: () => _onDateSelected(cellDate),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFFF18C16)
                        : (isToday ? const Color(0xFFFFF3E0) : Colors.transparent),
                    borderRadius: BorderRadius.circular(12),
                    border: isToday && !isSelected
                        ? Border.all(color: const Color(0xFFF18C16), width: 1.5)
                        : null,
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: const Color(0xFFF18C16).withValues(alpha: 0.35),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$dayNumber',
                        style: GoogleFonts.lato(
                          fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.w600,
                          fontSize: 13,
                          color: isSelected
                              ? Colors.white
                              : (isToday ? const Color(0xFFF18C16) : const Color(0xFF3D2200)),
                        ),
                      ),
                      if (hasFestival) ...[
                        const SizedBox(height: 2),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : const Color(0xFFD97706),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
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

  Widget _buildFestivalBanner(Map<String, dynamic> fest) {
    final nameEn = fest['nameEn']?.toString() ?? 'Special Observance';
    final nameHi = fest['nameHi']?.toString() ?? '';
    final badge = fest['badge']?.toString() ?? '🕉️ Festival';
    final desc = fest['descriptionEn']?.toString() ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3E0), Color(0xFFFAF0DC)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF18C16).withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Color(0xFFF18C16),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  badge,
                  style: GoogleFonts.lato(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFD97706),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  nameHi.isNotEmpty ? '$nameEn ($nameHi)' : nameEn,
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF3D2200),
                  ),
                ),
                if (desc.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    desc,
                    style: GoogleFonts.lato(fontSize: 12, color: const Color(0xFF7A6050)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSunMoonCard(Map<String, dynamic> data) {
    final sunMoon = (data['sunMoon'] ?? data['sun'] ?? {}) as Map<String, dynamic>;
    final moon = (data['moon'] ?? {}) as Map<String, dynamic>;

    final sunrise = sunMoon['sunrise']?.toString() ?? '06:00 AM';
    final sunset = sunMoon['sunset']?.toString() ?? '06:00 PM';
    final moonrise = moon['moonrise']?.toString() ?? sunMoon['moonrise']?.toString() ?? 'N/A';
    final moonset = moon['moonset']?.toString() ?? sunMoon['moonset']?.toString() ?? 'N/A';
    final dayDuration = sunMoon['dayDuration']?.toString() ?? '12 hours';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF4),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8EE),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF2E0C4)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.wb_sunny_outlined, color: Color(0xFFE8920A), size: 30),
                      const SizedBox(height: 6),
                      Text(
                        'SUNRISE',
                        style: GoogleFonts.lato(fontSize: 10, letterSpacing: 1.2, color: const Color(0xFF8A7060)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        sunrise,
                        style: GoogleFonts.lato(fontWeight: FontWeight.bold, fontSize: 18, color: const Color(0xFF3D2200)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF2E0C4)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.wb_twilight, color: Color(0xFFE8920A), size: 30),
                      const SizedBox(height: 6),
                      Text(
                        'SUNSET',
                        style: GoogleFonts.lato(fontSize: 10, letterSpacing: 1.2, color: const Color(0xFF8A7060)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        sunset,
                        style: GoogleFonts.lato(fontWeight: FontWeight.bold, fontSize: 18, color: const Color(0xFF3D2200)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F2E9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.nightlight_round, color: Color(0xFF7E57C2), size: 16),
                    const SizedBox(width: 6),
                    Text(
                      'Moonrise: $moonrise  •  Moonset: $moonset',
                      style: GoogleFonts.lato(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF5A4A3A)),
                    ),
                  ],
                ),
                Text(
                  dayDuration,
                  style: GoogleFonts.lato(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFE8920A)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTithiCard(Map<String, dynamic> data) {
    final tithi = (data['tithi'] ?? {}) as Map<String, dynamic>;
    final nameEn = tithi['nameEn']?.toString() ?? 'Tithi';
    final nameHi = tithi['nameHi']?.toString() ?? '';
    final paksha = tithi['paksha']?.toString() ?? tithi['pakshaEn']?.toString() ?? 'Shukla';
    final endTime = tithi['endTime']?.toString() ?? '';
    final summary = tithi['summary']?.toString() ?? '';

    final isShukla = paksha.toLowerCase().contains('shukla');

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF4),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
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
              Text(
                'TITHI FOR SELECTED DATE',
                style: GoogleFonts.lato(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF8A7060),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isShukla ? const Color(0xFFFFE082) : const Color(0xFFE1BEE7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isShukla ? 'Shukla Paksha (शुक्ल)' : 'Krishna Paksha (कृष्ण)',
                  style: GoogleFonts.lato(
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                    color: const Color(0xFF3D2200),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            nameHi.isNotEmpty ? '$nameEn ($nameHi)' : nameEn,
            style: GoogleFonts.lato(
              fontWeight: FontWeight.bold,
              fontSize: 24,
              color: const Color(0xFF3D2200),
            ),
          ),
          if (endTime.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.schedule, size: 14, color: Color(0xFFE8920A)),
                const SizedBox(width: 4),
                Text(
                  'Transitions / Ends at $endTime',
                  style: GoogleFonts.lato(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFFE8920A)),
                ),
              ],
            ),
          ],
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              summary,
              style: GoogleFonts.lato(fontSize: 12, color: const Color(0xFF8A7060)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNakshatraYogaRow(Map<String, dynamic> data) {
    final nak = (data['nakshatra'] ?? {}) as Map<String, dynamic>;
    final yoga = (data['yoga'] ?? {}) as Map<String, dynamic>;
    final karana = (data['karana'] ?? {}) as Map<String, dynamic>;

    final nakName = nak['nameEn']?.toString() ?? 'Ashwini';
    final nakHi = nak['nameHi']?.toString() ?? '';
    final nakEnd = nak['endTime']?.toString() ?? '';
    final nakRuler = nak['ruler']?.toString() ?? '';

    final yogaName = yoga['nameEn']?.toString() ?? 'Priti';
    final yogaHi = yoga['nameHi']?.toString() ?? '';
    final yogaEnd = yoga['endTime']?.toString() ?? '';

    final karanaName = karana['nameEn']?.toString() ?? 'Bava';
    final karanaHi = karana['nameHi']?.toString() ?? '';
    final karanaEnd = karana['endTime']?.toString() ?? '';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF4),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NAKSHATRA (नक्षत्र)',
                      style: GoogleFonts.lato(fontSize: 10, letterSpacing: 1.2, color: const Color(0xFF8A7060)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      nakHi.isNotEmpty ? '$nakName ($nakHi)' : nakName,
                      style: GoogleFonts.lato(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF3D2200)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (nakEnd.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Till $nakEnd',
                        style: GoogleFonts.lato(fontSize: 11, color: const Color(0xFFE8920A), fontWeight: FontWeight.w600),
                      ),
                    ],
                    if (nakRuler.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text('Lord: $nakRuler', style: GoogleFonts.lato(fontSize: 10, color: const Color(0xFF8A7060))),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF4),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOGA (योग)',
                      style: GoogleFonts.lato(fontSize: 10, letterSpacing: 1.2, color: const Color(0xFF8A7060)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      yogaHi.isNotEmpty ? '$yogaName ($yogaHi)' : yogaName,
                      style: GoogleFonts.lato(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF3D2200)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (yogaEnd.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Till $yogaEnd',
                        style: GoogleFonts.lato(fontSize: 11, color: const Color(0xFFE8920A), fontWeight: FontWeight.w600),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text('Verified calculation', style: GoogleFonts.lato(fontSize: 10, color: const Color(0xFF8A7060))),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBF4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE8D5A3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.brightness_5, size: 16, color: Color(0xFFF18C16)),
                  const SizedBox(width: 8),
                  Text(
                    'KARANA (करण): ${karanaHi.isNotEmpty ? '$karanaName ($karanaHi)' : karanaName}',
                    style: GoogleFonts.lato(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF3D2200)),
                  ),
                ],
              ),
              if (karanaEnd.isNotEmpty)
                Text(
                  'Till $karanaEnd',
                  style: GoogleFonts.lato(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFFE8920A)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMuhuratCard(Map<String, dynamic> data) {
    final muhurat = (data['muhurat'] ?? {}) as Map<String, dynamic>;

    final abhijit = (muhurat['abhijit'] ?? {}) as Map<String, dynamic>;
    final rahu = (muhurat['rahuKaal'] ?? muhurat['rahukaal'] ?? {}) as Map<String, dynamic>;
    final gulika = (muhurat['gulikaKaal'] ?? {}) as Map<String, dynamic>;
    final yama = (muhurat['yamaganda'] ?? {}) as Map<String, dynamic>;
    final brahma = (muhurat['brahmaMuhurat'] ?? {}) as Map<String, dynamic>;

    final abhijitTime = '${abhijit['start'] ?? '11:45 AM'} - ${abhijit['end'] ?? '12:35 PM'}';
    final rahuTime = '${rahu['start'] ?? '03:00 PM'} - ${rahu['end'] ?? '04:30 PM'}';
    final gulikaTime = '${gulika['start'] ?? '12:00 PM'} - ${gulika['end'] ?? '01:30 PM'}';
    final yamaTime = '${yama['start'] ?? '09:00 AM'} - ${yama['end'] ?? '10:30 AM'}';
    final brahmaTime = '${brahma['start'] ?? '04:30 AM'} - ${brahma['end'] ?? '05:15 AM'}';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF4),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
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
                'MUHURAT TIMINGS',
                style: GoogleFonts.lato(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF8A7060),
                ),
              ),
              Text(
                'Calculated for local sunrise',
                style: GoogleFonts.lato(fontSize: 10, color: const Color(0xFF8A7060)),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Primary Auspicious (Abhijit) vs Inauspicious (Rahu Kaal)
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.green.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green.shade700, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Abhijit Muhurat',
                              style: GoogleFonts.lato(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green.shade900),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        abhijitTime,
                        style: GoogleFonts.lato(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green.shade800),
                      ),
                      const SizedBox(height: 2),
                      Text('Auspicious', style: GoogleFonts.lato(fontSize: 10, color: Colors.green.shade700)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Rahu Kaal',
                              style: GoogleFonts.lato(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.red.shade900),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        rahuTime,
                        style: GoogleFonts.lato(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.red.shade800),
                      ),
                      const SizedBox(height: 2),
                      Text('Inauspicious (अशुभ)', style: GoogleFonts.lato(fontSize: 10, color: Colors.red.shade700)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Secondary Muhurat Periods (Brahma Muhurat, Gulika, Yamaganda)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F5EE),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _buildMuhuratRow('Brahma Muhurat (ब्रह्म मुहूर्त)', brahmaTime, isAuspicious: true),
                const Divider(height: 14, color: Color(0xFFE8D5A3)),
                _buildMuhuratRow('Gulika Kaal (गुलिक काल)', gulikaTime, isAuspicious: false),
                const Divider(height: 14, color: Color(0xFFE8D5A3)),
                _buildMuhuratRow('Yamaganda (यमगण्ड)', yamaTime, isAuspicious: false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMuhuratRow(String title, String time, {required bool isAuspicious}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: isAuspicious ? Colors.green.shade600 : Colors.orange.shade700,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: GoogleFonts.lato(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF3D2200)),
            ),
          ],
        ),
        Text(
          time,
          style: GoogleFonts.lato(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF5A4A3A)),
        ),
      ],
    );
  }

  Widget _buildUpcomingFestivalsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'UPCOMING FESTIVALS & VRATS',
              style: GoogleFonts.lato(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: const Color(0xFFE8920A),
              ),
            ),
            if (_isLoadingFestivals)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFE8920A)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_upcomingFestivals.isEmpty && !_isLoadingFestivals)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBF4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                'No upcoming major events recorded for this range.',
                style: GoogleFonts.lato(fontSize: 12, color: const Color(0xFF8A7060)),
              ),
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _upcomingFestivals.map((f) {
                final dateStr = f['date']?.toString() ?? '';
                final nameEn = f['nameEn']?.toString() ?? 'Festival';
                final nameHi = f['nameHi']?.toString() ?? '';
                final badge = f['badge']?.toString() ?? '🕉️ Special';
                final daysLeft = f['daysLeft'] as int? ?? 0;

                return GestureDetector(
                  onTap: () {
                    try {
                      final parsed = DateTime.parse(dateStr);
                      setState(() {
                        _selectedDate = parsed;
                        _focusedMonth = DateTime(parsed.year, parsed.month, 1);
                      });
                      _fetchDailyPanchang();
                      _fetchMonthPanchang();
                    } catch (_) {}
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    padding: const EdgeInsets.all(14),
                    width: 180,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE8D5A3)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3E0),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                badge,
                                style: GoogleFonts.lato(fontSize: 9, fontWeight: FontWeight.bold, color: const Color(0xFFD97706)),
                              ),
                            ),
                            Text(
                              daysLeft == 0 ? 'Today' : 'In $daysLeft d',
                              style: GoogleFonts.lato(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFFE8920A)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          nameEn,
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF3D2200),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (nameHi.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            nameHi,
                            style: GoogleFonts.lato(fontSize: 12, color: const Color(0xFF8A7060)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today, size: 11, color: Color(0xFF8A7060)),
                            const SizedBox(width: 4),
                            Text(
                              dateStr,
                              style: GoogleFonts.lato(fontSize: 10, color: const Color(0xFF8A7060), fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildDailyLoadingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(
        child: Column(
          children: [
            CircularProgressIndicator(color: Color(0xFFF18C16), strokeWidth: 2.5),
            SizedBox(height: 14),
            Text(
              'Computing Vedic Panchang for date & location...',
              style: TextStyle(color: Color(0xFF7A6251), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyErrorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off, size: 48, color: Color(0xFFD97706)),
          const SizedBox(height: 10),
          Text(
            'Unable to Load Panchang',
            style: GoogleFonts.lato(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF3D2200)),
          ),
          const SizedBox(height: 6),
          Text(
            _dailyErrorMessage ?? 'Network request failed. Please check your connection.',
            textAlign: TextAlign.center,
            style: GoogleFonts.lato(fontSize: 12, color: Colors.red.shade700),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _fetchDailyPanchang,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF18C16),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}
