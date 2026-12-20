import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _userBookings = [];
  bool _isLoading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchBookings();
    _startTimer();
    languageService.addListener(_onLangChange);
  }

  void _onLangChange() {
    if (mounted) setState(() {});
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _fetchBookings() async {
    setState(() => _isLoading = true);
    final bookings = await ApiService.getUserBookings();
    if (mounted) {
      setState(() {
        _userBookings = bookings;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    languageService.removeListener(_onLangChange);
    _timer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF6EE),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF6EE),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F2937)),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/profile');
            }
          },
        ),
        title: Text(
          languageService.isHindi ? 'मेरी बुकिंग्स' : 'My Booked Rituals',
          style: GoogleFonts.lato(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1F2937),
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFD97706),
          labelColor: const Color(0xFFD97706),
          unselectedLabelColor: const Color(0xFF6B5B52),
          labelStyle: GoogleFonts.lato(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: [
            Tab(text: languageService.isHindi ? 'आगामी अनुष्ठान' : 'Upcoming Rituals'),
            Tab(text: languageService.isHindi ? 'पूर्ण अनुष्ठान' : 'Completed Rites'),
          ],
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFFD97706)),
              )
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildBookingsList(
                    _userBookings
                        .where((b) =>
                            b['status'] != 'COMPLETED' &&
                            b['status'] != 'CANCELLED')
                        .toList(),
                    isUpcoming: true,
                  ),
                  _buildBookingsList(
                    _userBookings
                        .where((b) => b['status'] == 'COMPLETED')
                        .toList(),
                    isUpcoming: false,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildBookingsList(List<Map<String, dynamic>> list,
      {required bool isUpcoming}) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFFFFF3E0),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.calendar_month_outlined,
                size: 48,
                color: Color(0xFFD97706),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isUpcoming
                  ? (languageService.isHindi
                      ? 'अभी तक कोई बुकिंग नहीं है'
                      : 'No Upcoming Bookings')
                  : (languageService.isHindi
                      ? 'अभी तक कोई पूर्ण अनुष्ठान नहीं'
                      : 'No Completed Bookings Yet'),
              style: GoogleFonts.lato(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isUpcoming
                  ? (languageService.isHindi
                      ? 'वैदिक अनुष्ठानों का अन्वेषण करें और प्रमाणित पंडित बुक करें।'
                      : 'Explore rituals and book certified Vedic pandits.')
                  : (languageService.isHindi
                      ? 'आपके पूर्ण किए गए अनुष्ठान यहां दिखाई देंगे।'
                      : 'Your past completed rituals will appear here.'),
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(
                fontSize: 13,
                color: const Color(0xFF6B5B52),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => context.go('/book'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Explore Rituals',
                style: GoogleFonts.lato(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final booking = list[index];
        return _buildBookingCard(booking, isUpcoming: isUpcoming);
      },
    );
  }

  Widget _buildBookingCard(Map<String, dynamic> booking,
      {required bool isUpcoming}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6EE),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFD97706).withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  booking['id'] ?? 'PS-BK-0000',
                  style: GoogleFonts.lato(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFD97706),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isUpcoming ? Colors.green.shade100 : Colors.blue.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isUpcoming ? 'CONFIRMED' : 'COMPLETED',
                  style: GoogleFonts.lato(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: isUpcoming ? Colors.green.shade800 : Colors.blue.shade800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Text(
            booking['pooja']?['title'] ?? booking['poojaTitle'] ?? 'Vedic Ritual',
            style: GoogleFonts.lato(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 6),
          Builder(builder: (context) {
            final createdAtStr = booking['createdAt'];
            bool isAllocating = false;
            int remainingSecs = 0;
            if (booking['allocationMode'] == 'auto' && createdAtStr != null) {
              final createdAt = DateTime.tryParse(createdAtStr);
              if (createdAt != null) {
                final diff = DateTime.now().difference(createdAt);
                if (diff.inSeconds < 180) {
                  isAllocating = true;
                  remainingSecs = 180 - diff.inSeconds;
                }
              }
            }

            final panditDisplayName = booking['pandit']?['name'] ??
                booking['panditName'] ??
                (booking['panditId'] != null ? 'Vedic Pandit' : 'Auto-Allocating Acharya');

            return Row(
              children: [
                Icon(
                  isAllocating ? Icons.hourglass_empty : Icons.person_outline,
                  size: 16,
                  color: const Color(0xFFD97706),
                ),
                const SizedBox(width: 6),
                Text(
                  isAllocating
                      ? 'Allocating Acharya (${remainingSecs ~/ 60}m ${remainingSecs % 60}s)'
                      : panditDisplayName,
                  style: GoogleFonts.lato(
                    fontSize: 13,
                    fontWeight: isAllocating ? FontWeight.bold : FontWeight.w600,
                    color: isAllocating ? const Color(0xFFD97706) : const Color(0xFF6B5B52),
                  ),
                ),
              ],
            );
          }),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.event, size: 16, color: Color(0xFFD97706)),
              const SizedBox(width: 6),
              Text(
                booking['bookingTime'] != null
                    ? (booking['bookingTime'].toString().contains('T')
                        ? '${booking['bookingTime'].toString().split('T').first} at ${booking['bookingTime'].toString().split('T').last.substring(0, 5)}'
                        : booking['bookingTime'].toString())
                    : '${booking['date'] ?? 'Scheduled Date'} ${booking['timeSlot'] ?? ''}',
                style: GoogleFonts.lato(
                  fontSize: 13,
                  color: const Color(0xFF6B5B52),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  size: 16, color: Color(0xFFD97706)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  booking['venueAddress'] ?? booking['address'] ?? (booking['mode'] == 'ONLINE' ? 'Online E-Pooja Session' : 'Devotee Residence'),
                  style: GoogleFonts.lato(
                    fontSize: 12.5,
                    color: const Color(0xFF6B5B52),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(color: Color(0xFFE5E7EB), height: 1),
          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Paid',
                    style: GoogleFonts.lato(
                      fontSize: 11,
                      color: const Color(0xFF6B5B52),
                    ),
                  ),
                  Text(
                    '₹${booking['totalAmount'] ?? 0}',
                    style: GoogleFonts.lato(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFD97706),
                    ),
                  ),
                ],
              ),
              Builder(builder: (context) {
                final createdAtStr = booking['createdAt'];
                bool isAllocating = false;
                if (booking['allocationMode'] == 'auto' && createdAtStr != null) {
                  final createdAt = DateTime.parse(createdAtStr);
                  final diff = DateTime.now().difference(createdAt);
                  if (diff.inSeconds < 180) {
                    isAllocating = true;
                  }
                }

                final canTrack = ['CONFIRMED', 'HEADING_TO_VENUE', 'ARRIVED', 'PUJA_STARTED', 'IN_PROGRESS'].contains(booking['status']);
                return Row(
                  children: [
                    if (canTrack && !isAllocating) ...[
                      ElevatedButton.icon(
                        onPressed: () {
                          final id = booking['id']?.toString() ?? '';
                          context.push('/tracking?bookingId=$id');
                        },
                        icon: const Icon(Icons.location_on, size: 14),
                        label: Text(
                          'Track Live',
                          style: GoogleFonts.lato(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD97706),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    OutlinedButton(
                      onPressed: isAllocating
                          ? null
                          : () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Connecting to ${booking['panditName']}...',
                                    style: GoogleFonts.lato(),
                                  ),
                                  backgroundColor: const Color(0xFFD97706),
                                ),
                              );
                            },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: isAllocating
                              ? Colors.grey.shade400
                              : const Color(0xFFD97706),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        minimumSize: const Size(0, 36),
                      ),
                      child: Text(
                        isAllocating ? 'Assigning...' : 'Contact Pandit',
                        style: GoogleFonts.lato(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isAllocating
                              ? Colors.grey.shade500
                              : const Color(0xFFD97706),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ],
          ),
        ],
      ),
    );
  }
}
