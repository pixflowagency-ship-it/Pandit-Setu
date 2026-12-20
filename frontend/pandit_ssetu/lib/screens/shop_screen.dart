import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../services/api_service.dart';
import '../services/cart_service.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/app_side_drawer.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  String _selectedCategory = 'All';
  String _sortBy = 'Relevance';
  bool _onlyInStock = false;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounceTimer;

  // Pagination state
  int _currentPage = 1;
  static const int _pageSize = 30;
  bool _hasMore = true;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;

  List<Map<String, dynamic>> _allProducts = [];

  // Curated store categories with icons reflecting real catalogue
  static const List<Map<String, String>> _categories = [
    {'name': 'All', 'label': 'All (सभी)', 'icon': '🪔'},
    {'name': 'Samagri', 'label': 'Pooja Samagri', 'icon': '🌿'},
    {'name': 'Havan', 'label': 'Havan (हवन)', 'icon': '🔥'},
    {'name': 'Kalash', 'label': 'Kalash (कलश)', 'icon': '🏺'},
    {'name': 'Dhoop', 'label': 'Dhoop & Agarbatti', 'icon': '💨'},
    {'name': 'Deepak', 'label': 'Diya & Batti', 'icon': '🪔'},
    {'name': 'Idols', 'label': 'Idols & Murtis', 'icon': '🕉️'},
    {'name': 'Vastra', 'label': 'Vastra (वस्त्र)', 'icon': '🧣'},
    {'name': 'Ready Pooja Kits', 'label': 'Pooja Kits', 'icon': '📦'},
    {'name': 'General Pooja Material', 'label': 'General Samagri', 'icon': '✨'},
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadProducts(page: 1);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 250) {
      if (!_isLoading && !_isLoadingMore && _hasMore) {
        _loadMore();
      }
    }
  }

  void _onSearchChanged(String query) {
    setState(() {});
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      _resetAndFetch();
    });
  }

  Future<void> _resetAndFetch() async {
    setState(() {
      _currentPage = 1;
      _hasMore = true;
      _errorMessage = null;
      _allProducts = [];
    });
    await _loadProducts(page: 1);
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    await _loadProducts(page: _currentPage + 1, isNextPage: true);
  }

  Future<void> _loadProducts({required int page, bool isNextPage = false}) async {
    if (!isNextPage) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final queryCategory = _selectedCategory == 'All' ? null : _selectedCategory;
      final querySearch = _searchController.text.trim().isNotEmpty ? _searchController.text.trim() : null;

      final rawItems = await ApiService.getProducts(
        page: page,
        limit: _pageSize,
        category: queryCategory,
        search: querySearch,
      );

      final List<Map<String, dynamic>> loadedProducts = [];

      for (var item in rawItems) {
        final double price = double.tryParse(item['price']?.toString() ?? '150') ?? 150.0;
        final bool isActive = item['isActive'] == true || item['status'] == 'Active';
        final List<dynamic> rawSamagri = item['samagri'] is List ? item['samagri'] : [];
        final List<String> samagriList = rawSamagri.map((e) => e.toString()).toList();
        if (samagriList.isEmpty && item['unit'] != null) {
          samagriList.add('Unit: ${item['unit']}');
        }

        loadedProducts.add({
          'id': item['id']?.toString() ?? item['productId']?.toString() ?? '',
          'productId': item['productId']?.toString() ?? '',
          'name': item['name']?.toString() ?? 'Pooja Samagri',
          'description': item['description']?.toString() ?? '',
          'price': price,
          'category': item['category']?.toString() ?? 'General Pooja Material',
          'subCategory': item['subCategory']?.toString() ?? '',
          'badge': item['badge']?.toString() ?? (isActive ? 'IN STOCK' : 'OUT OF STOCK'),
          'isActive': isActive,
          'samagri': samagriList,
          'imageUrl': item['imageUrl']?.toString() ?? '',
          'unit': item['unit']?.toString() ?? '1 Pack',
        });
      }

      if (mounted) {
        setState(() {
          if (isNextPage) {
            // Deduplicate items
            final Set<String> existingIds = _allProducts.map((p) => p['id'].toString()).toSet();
            for (var item in loadedProducts) {
              if (!existingIds.contains(item['id'].toString())) {
                _allProducts.add(item);
                existingIds.add(item['id'].toString());
              }
            }
            _currentPage = page;
            _isLoadingMore = false;
          } else {
            _allProducts = loadedProducts;
            _currentPage = 1;
            _isLoading = false;
          }

          if (loadedProducts.length < _pageSize) {
            _hasMore = false;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get _filteredAndSortedProducts {
    List<Map<String, dynamic>> list = [..._allProducts];

    // Filter in-stock only if toggled
    if (_onlyInStock) {
      list = list.where((p) => p['isActive'] == true).toList();
    }

    // Sort order
    if (_sortBy == 'Price: Low to High') {
      list.sort((a, b) => (a['price'] as double).compareTo(b['price'] as double));
    } else if (_sortBy == 'Price: High to Low') {
      list.sort((a, b) => (b['price'] as double).compareTo(a['price'] as double));
    } else if (_sortBy == 'Category') {
      list.sort((a, b) {
        int catCompare = (a['category'] as String? ?? '').compareTo(b['category'] as String? ?? '');
        if (catCompare != 0) return catCompare;
        return (a['name'] as String? ?? '').compareTo(b['name'] as String? ?? '');
      });
    }

    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF3E6),
      drawer: const AppSideDrawer(),
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              color: const Color(0xFFF18C16),
              onRefresh: _resetAndFetch,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // 1. Compact Header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 8),
                      child: _buildHeader(),
                    ),
                  ),

                  // 2. Rounded Search Bar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: _buildSearchBar(),
                    ),
                  ),

                  // 3. Compact Horizontal Category Rail
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: _buildCategoryRail(),
                    ),
                  ),

                  // 4. Horizontal Filter & Sort Bar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: _buildFilterSortRow(),
                    ),
                  ),

                  // 5. Promotional Vedic Certified Banner
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: _buildPromotionalBanner(),
                    ),
                  ),

                  // 6. Dense 2-Column Product Grid or State Indicators
                  if (_isLoading)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(color: Color(0xFFF18C16), strokeWidth: 2.5),
                            SizedBox(height: 14),
                            Text(
                              'Loading sacred Pooja store...',
                              style: TextStyle(color: Color(0xFF8A7060), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (_errorMessage != null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildErrorState(),
                    )
                  else if (_filteredAndSortedProducts.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildEmptyState(),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      sliver: SliverGrid(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.68,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final product = _filteredAndSortedProducts[index];
                            return _DenseProductCard(product: product);
                          },
                          childCount: _filteredAndSortedProducts.length,
                        ),
                      ),
                    ),

                  // 7. Pagination loading indicator
                  if (_isLoadingMore)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: CircularProgressIndicator(color: Color(0xFFF18C16), strokeWidth: 2.0),
                        ),
                      ),
                    ),

                  // Extra bottom padding to avoid floating cart bar and bottom navigation overlay
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 110),
                  ),
                ],
              ),
            ),

            // 8. Floating Bottom Checkout Bar (Blinkit-inspired dense view cart strip)
            Positioned(
              left: 16,
              right: 16,
              bottom: 12,
              child: _buildFloatingCartBar(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentPath: '/shop'),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Builder(
              builder: (ctx) => GestureDetector(
                onTap: () => Scaffold.of(ctx).openDrawer(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE8D5A3)),
                  ),
                  child: const Icon(Icons.menu, size: 20, color: Color(0xFF5A4A3A)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: Color(0xFFF18C16),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.shopping_bag, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SERV MANGAL',
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF3D2200),
                    height: 1.1,
                  ),
                ),
                Text(
                  'Pooja Store & Samagri',
                  style: GoogleFonts.lato(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFE8920A),
                  ),
                ),
              ],
            ),
          ],
        ),
        ListenableBuilder(
          listenable: CartService.instance,
          builder: (context, _) {
            final cartCount = CartService.instance.totalItemCount;
            return GestureDetector(
              onTap: () => context.push('/cart'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE8D5A3)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.shopping_cart_outlined, size: 18, color: Color(0xFF3D2200)),
                    if (cartCount > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF18C16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$cartCount',
                          style: GoogleFonts.lato(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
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
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8D5A3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        style: GoogleFonts.lato(fontSize: 14, color: const Color(0xFF3D2200)),
        decoration: InputDecoration(
          hintText: 'Search Pooja Samagri, Idols & more',
          hintStyle: GoogleFonts.lato(fontSize: 13, color: const Color(0xFF8A7060)),
          prefixIcon: const Icon(Icons.search, color: Color(0xFFE8920A), size: 20),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18, color: Color(0xFF8A7060)),
                  onPressed: () {
                    _searchController.clear();
                    _resetAndFetch();
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildCategoryRail() {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final isSelected = _selectedCategory == cat['name'];

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(cat['icon']!, style: const TextStyle(fontSize: 13)),
                  const SizedBox(width: 5),
                  Text(
                    cat['label']!,
                    style: GoogleFonts.lato(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isSelected ? Colors.white : const Color(0xFF3D2200),
                    ),
                  ),
                ],
              ),
              selected: isSelected,
              showCheckmark: false,
              selectedColor: const Color(0xFFF18C16),
              backgroundColor: Colors.white,
              elevation: 0,
              side: BorderSide(
                color: isSelected ? const Color(0xFFF18C16) : const Color(0xFFE8D5A3),
                width: 1,
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              onSelected: (val) {
                setState(() => _selectedCategory = cat['name']!);
                _resetAndFetch();
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterSortRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          // Sort Options Dropdown Chip
          PopupMenuButton<String>(
            initialValue: _sortBy,
            onSelected: (val) {
              setState(() => _sortBy = val);
            },
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            itemBuilder: (ctx) => [
              const PopupMenuItem(value: 'Relevance', child: Text('Relevance')),
              const PopupMenuItem(value: 'Price: Low to High', child: Text('Price: Low to High')),
              const PopupMenuItem(value: 'Price: High to Low', child: Text('Price: High to Low')),
              const PopupMenuItem(value: 'Category', child: Text('Category')),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE8D5A3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.sort, size: 14, color: Color(0xFFE8920A)),
                  const SizedBox(width: 4),
                  Text(
                    _sortBy,
                    style: GoogleFonts.lato(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF3D2200),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down, size: 16, color: Color(0xFF8A7060)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // In-Stock Only Toggle Chip
          GestureDetector(
            onTap: () {
              setState(() => _onlyInStock = !_onlyInStock);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _onlyInStock ? const Color(0xFFFFF3E0) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _onlyInStock ? const Color(0xFFF18C16) : const Color(0xFFE8D5A3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _onlyInStock ? Icons.check_box : Icons.check_box_outline_blank,
                    size: 14,
                    color: _onlyInStock ? const Color(0xFFF18C16) : const Color(0xFF8A7060),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'In Stock Only',
                    style: GoogleFonts.lato(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _onlyInStock ? const Color(0xFFF18C16) : const Color(0xFF3D2200),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Catalog items counter badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF2E6D0),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              '${_filteredAndSortedProducts.length} Items',
              style: GoogleFonts.lato(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF8A7060),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromotionalBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3E0), Color(0xFFFAF0DC)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8D5A3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              color: Color(0xFFF18C16),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.verified, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '100% Shuddh & Vedic Certified Samagri',
                  style: GoogleFonts.lato(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF3D2200),
                  ),
                ),
                Text(
                  'Authored for daily pooja, hawan & temple rituals',
                  style: GoogleFonts.lato(fontSize: 10, color: const Color(0xFF7A6050)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingCartBar() {
    return ListenableBuilder(
      listenable: CartService.instance,
      builder: (context, _) {
        final totalCount = CartService.instance.totalItemCount;
        if (totalCount == 0) return const SizedBox.shrink();

        final subtotal = CartService.instance.subtotal;

        return GestureDetector(
          onTap: () => context.push('/cart'),
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF18C16), Color(0xFFD97706)],
              ),
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF18C16).withValues(alpha: 0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '$totalCount ${totalCount == 1 ? "ITEM" : "ITEMS"}  •  ₹${subtotal.toInt()}',
                      style: GoogleFonts.lato(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      'View Cart',
                      style: GoogleFonts.lato(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 13),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 64, color: Color(0xFFE8D5A3)),
            const SizedBox(height: 12),
            Text(
              'No Sacred Items Found',
              style: GoogleFonts.lato(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF3D2200),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Try adjusting your search keywords or switching category filters.',
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(fontSize: 12, color: const Color(0xFF8A7060)),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _selectedCategory = 'All';
                  _onlyInStock = false;
                  _sortBy = 'Relevance';
                });
                _resetAndFetch();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF18C16),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Reset All Filters'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off, size: 56, color: Color(0xFFD97706)),
            const SizedBox(height: 12),
            Text(
              'Failed to Load Products',
              style: GoogleFonts.lato(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF3D2200),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _errorMessage ?? 'Network error. Please check your internet connection.',
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(fontSize: 12, color: Colors.red.shade700),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _resetAndFetch,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF18C16),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Blinkit-inspired dense 2-column mobile product card with inline ADD / quantity stepper
class _DenseProductCard extends StatelessWidget {
  final Map<String, dynamic> product;

  const _DenseProductCard({required this.product});

  String _getProductImageUrl(Map<String, dynamic> p) {
    if (p['imageUrl'] != null && (p['imageUrl'] as String).isNotEmpty) {
      return p['imageUrl'];
    }
    final cat = (p['category'] as String? ?? '');
    final name = (p['name'] as String? ?? '');

    if (cat.contains('Kalash') || name.contains('कलश')) {
      return 'https://images.unsplash.com/photo-1608306448197-e83633f1261c?w=400&q=80';
    } else if (name.contains('नारियल') || name.contains('अक्षत') || name.contains('चावल')) {
      return 'https://images.unsplash.com/photo-1617981408346-39acb6da1b64?w=400&q=80';
    } else if (name.contains('फूल') || name.contains('पत्ते') || cat.contains('पुष्प')) {
      return 'https://images.unsplash.com/photo-1563245372-f21724e3856d?w=400&q=80';
    } else if (name.contains('हल्दी') || name.contains('कुमकुम') || name.contains('रोली')) {
      return 'https://images.unsplash.com/photo-1596704017254-9b121068fb31?w=400&q=80';
    } else if (cat.contains('हवन') || name.contains('हवन')) {
      return 'https://images.unsplash.com/photo-1605152276897-4f618f831968?w=400&q=80';
    } else if (cat.contains('दीपक') || name.contains('दीपक') || name.contains('आरती')) {
      return 'https://images.unsplash.com/photo-1609102434313-f938d87a718b?w=400&q=80';
    }
    return 'https://images.unsplash.com/photo-1596704017254-9b121068fb31?w=400&q=80';
  }

  @override
  Widget build(BuildContext context) {
    final productId = product['id'].toString();
    final name = product['name']?.toString() ?? 'Pooja Samagri';
    final price = (product['price'] as num).toDouble();
    final originalPrice = (price * 1.25).roundToDouble();
    final unit = product['unit']?.toString() ?? '1 Pack';
    final isAvailable = product['isActive'] == true;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF2E6D0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Image Area with Badging
          Expanded(
            flex: 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                  child: Image.network(
                    _getProductImageUrl(product),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: const Color(0xFFFAF0DC),
                      child: const Center(
                        child: Icon(Icons.self_improvement, size: 36, color: Color(0xFFE8920A)),
                      ),
                    ),
                  ),
                ),
                if (!isAvailable)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Out of Stock',
                        style: GoogleFonts.lato(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Bottom Content Area
          Expanded(
            flex: 6,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Title and Unit
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        unit,
                        style: GoogleFonts.lato(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF8A7060),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.lato(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF3D2200),
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),

                  // Price and Add / Quantity Stepper Row
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '₹${price.toInt()}',
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF3D2200),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '₹${originalPrice.toInt()}',
                            style: GoogleFonts.lato(
                              fontSize: 10,
                              decoration: TextDecoration.lineThrough,
                              color: const Color(0xFF8A7060),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // In-card ADD Button or Stepper
                      ListenableBuilder(
                        listenable: CartService.instance,
                        builder: (context, _) {
                          final currentItem = CartService.instance.items
                              .cast<CartItem?>()
                              .firstWhere((i) => i?.productId == productId, orElse: () => null);
                          final qty = currentItem?.quantity ?? 0;

                          if (!isAvailable) {
                            return Container(
                              height: 32,
                              width: double.infinity,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF2E6D0),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'UNAVAILABLE',
                                style: GoogleFonts.lato(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF8A7060),
                                ),
                              ),
                            );
                          }

                          if (qty == 0) {
                            return SizedBox(
                              height: 32,
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: () {
                                  CartService.instance.addItem(
                                    productId: productId,
                                    name: name,
                                    price: price,
                                    imageUrl: _getProductImageUrl(product),
                                    unit: unit,
                                    quantity: 1,
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFF18C16),
                                  side: const BorderSide(color: Color(0xFFF18C16), width: 1.5),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  padding: EdgeInsets.zero,
                                  backgroundColor: const Color(0xFFFFF8EE),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'ADD',
                                      style: GoogleFonts.lato(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.add, size: 14),
                                  ],
                                ),
                              ),
                            );
                          }

                          // Inline Quantity Stepper
                          return Container(
                            height: 32,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF18C16),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                InkWell(
                                  onTap: () {
                                    CartService.instance.updateQuantity(productId, qty - 1);
                                  },
                                  child: const SizedBox(
                                    width: 28,
                                    height: 32,
                                    child: Center(
                                      child: Icon(Icons.remove, size: 14, color: Colors.white),
                                    ),
                                  ),
                                ),
                                Text(
                                  '$qty',
                                  style: GoogleFonts.lato(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                InkWell(
                                  onTap: () {
                                    CartService.instance.updateQuantity(productId, qty + 1);
                                  },
                                  child: const SizedBox(
                                    width: 28,
                                    height: 32,
                                    child: Center(
                                      child: Icon(Icons.add, size: 14, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
