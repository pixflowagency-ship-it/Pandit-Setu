import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _transactions = [];

  @override
  void initState() {
    super.initState();
    languageService.addListener(_onLangChange);
    _loadTransactions();
  }

  @override
  void dispose() {
    languageService.removeListener(_onLangChange);
    super.dispose();
  }

  void _onLangChange() {
    if (mounted) setState(() {});
  }

  Future<void> _loadTransactions() async {
    setState(() => _isLoading = true);
    try {
      final list = await ApiService.getPaymentTransactions();
      if (mounted) {
        setState(() {
          _transactions = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isHindi = languageService.isHindi;

    return Scaffold(
      backgroundColor: const Color(0xFFFDFAF3),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFDFAF3),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF51381B)),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go('/profile');
            }
          },
        ),
        title: Text(
          languageService.t('payments', enFallback: 'Payments & Transactions', hiFallback: 'भुगतान एवं लेन-देन'),
          style: GoogleFonts.lato(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF51381B),
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFFE48F00)),
              )
            : RefreshIndicator(
                onRefresh: _loadTransactions,
                color: const Color(0xFFE48F00),
                child: _transactions.isEmpty
                    ? _buildEmptyState(isHindi)
                    : _buildTransactionsList(isHindi),
              ),
      ),
    );
  }

  Widget _buildEmptyState(bool isHindi) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 60),
      children: [
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF2D5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  size: 40,
                  color: Color(0xFFE48F00),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                languageService.t('no_transactions_yet',
                    enFallback: 'No payment transactions yet',
                    hiFallback: 'अभी तक कोई लेन-देन नहीं है'),
                textAlign: TextAlign.center,
                style: GoogleFonts.lato(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF51381B),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                languageService.t('no_transactions_sub',
                    enFallback: 'Your booking and store payment transactions will be recorded here.',
                    hiFallback: 'आपकी बुकिंग और स्टोर भुगतान यहाँ दिखाई देंगे।'),
                textAlign: TextAlign.center,
                style: GoogleFonts.lato(
                  fontSize: 13,
                  color: const Color(0xFF8D6A42),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => context.push('/book'),
                icon: const Icon(Icons.temple_hindu, color: Color(0xFFE48F00), size: 18),
                label: Text(
                  isHindi ? 'पूजा अनुष्ठान देखें' : 'Explore Vedic Rituals',
                  style: GoogleFonts.lato(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFE48F00),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFE48F00), width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionsList(bool isHindi) {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      itemCount: _transactions.length,
      itemBuilder: (context, index) {
        final tx = _transactions[index];
        final String title = tx['title']?.toString() ?? 'Ritual Payment';
        final num amount = (tx['amount'] is num) ? tx['amount'] as num : 0;
        final String status = (tx['status'] ?? 'PENDING').toString().toUpperCase();
        final String dateStr = _formatTxDate(tx['date']?.toString());
        final String refId = tx['referenceId']?.toString() ?? tx['id']?.toString() ?? '';
        final String paymentMethod = tx['paymentMethod']?.toString() ?? 'ONLINE';

        Color statusColor;
        Color statusBg;
        String statusLabel;

        if (status == 'PAID' || status == 'COMPLETED') {
          statusColor = const Color(0xFF1B5E20);
          statusBg = const Color(0xFFE8F5E9);
          statusLabel = isHindi ? 'सफल' : 'PAID';
        } else if (status == 'FAILED') {
          statusColor = const Color(0xFFB71C1C);
          statusBg = const Color(0xFFFFEBEE);
          statusLabel = isHindi ? 'विफल' : 'FAILED';
        } else {
          statusColor = const Color(0xFFE65100);
          statusBg = const Color(0xFFFFF3E0);
          statusLabel = isHindi ? 'लंबित' : 'PENDING';
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEFE5CD), width: 1),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF51381B).withValues(alpha: 0.05),
                blurRadius: 8,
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
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.lato(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF51381B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '₹${amount.toStringAsFixed(0)}',
                    style: GoogleFonts.lato(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF51381B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    dateStr,
                    style: GoogleFonts.lato(
                      fontSize: 12,
                      color: const Color(0xFF8D6A42),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      statusLabel,
                      style: GoogleFonts.lato(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              if (refId.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Ref: ${refId.length > 20 ? "${refId.substring(0, 18)}..." : refId}',
                      style: GoogleFonts.lato(
                        fontSize: 11,
                        color: const Color(0xFFA08B70),
                      ),
                    ),
                    Text(
                      paymentMethod,
                      style: GoogleFonts.lato(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF8D6A42),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  String _formatTxDate(String? isoString) {
    if (isoString == null || isoString.isEmpty) return 'Recent';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      final min = dt.minute.toString().padLeft(2, '0');
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hour:$min $ampm';
    } catch (_) {
      return isoString;
    }
  }
}
