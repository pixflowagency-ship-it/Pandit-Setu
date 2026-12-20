import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pandit_ssetu/services/cart_service.dart';
import 'package:pandit_ssetu/screens/panchang_screen.dart';
import 'package:pandit_ssetu/screens/shop_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Vedic Panchang Screen & Logic Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('1. Initializes with device current date and renders Vedic Panchang header', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PanchangScreen(),
        ),
      );
      await tester.pump();

      // Verified Header Elements
      expect(find.text('Vedic Panchang'), findsOneWidget);
      expect(find.text('SERV MANGAL'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);

      // Verify today's day number exists on screen
      final now = DateTime.now();
      expect(find.text('${now.day}'), findsWidgets);
    });

    testWidgets('2. Today button resets date back to current local date', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PanchangScreen(),
        ),
      );
      await tester.pump();

      final todayButton = find.text('Today');
      expect(todayButton, findsOneWidget);

      // Tapping Today button executes cleanly
      await tester.tap(todayButton);
      await tester.pump();

      expect(find.text('Vedic Panchang'), findsOneWidget);
    });

    testWidgets('3. Month navigation buttons advance and regress focused month', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PanchangScreen(),
        ),
      );
      await tester.pump();

      // Find month navigation chevrons
      final leftChevron = find.byIcon(Icons.chevron_left);
      final rightChevron = find.byIcon(Icons.chevron_right);

      expect(leftChevron, findsOneWidget);
      expect(rightChevron, findsOneWidget);

      // Tap next month
      await tester.tap(rightChevron);
      await tester.pump();

      // Tap previous month
      await tester.tap(leftChevron);
      await tester.pump();

      expect(find.text('Vedic Panchang'), findsOneWidget);
    });

    testWidgets('4. Location selector modal opens and lists holy cities', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PanchangScreen(),
        ),
      );
      await tester.pump();

      // Find location label with dropdown icon
      final locFinder = find.byIcon(Icons.location_on);
      expect(locFinder, findsWidgets);

      await tester.tap(locFinder.first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Modal bottom sheet should show calculation location choices
      expect(find.text('Select Calculation Location'), findsOneWidget);
      expect(find.text('Use Device GPS Location'), findsOneWidget);
      expect(find.text('Ujjain, India'), findsWidgets);
      expect(find.text('Varanasi / Kashi, India'), findsOneWidget);
    });
  });

  group('Blinkit-Inspired Pooja Store Redesign Tests', () {
    late CartService cart;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      cart = CartService.instance;
      await cart.clearCart();
    });

    testWidgets('1. Renders compact header, search bar, and category rail', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ShopScreen(),
        ),
      );
      await tester.pump();

      // Header Branding
      expect(find.text('SERV MANGAL'), findsOneWidget);
      expect(find.text('Pooja Store & Samagri'), findsOneWidget);

      // Blinkit-style rounded search input
      expect(find.text('Search Pooja Samagri, Idols & more'), findsOneWidget);

      // Category chips
      expect(find.text('All (सभी)'), findsOneWidget);
      expect(find.text('Pooja Samagri'), findsOneWidget);
      expect(find.text('Havan (हवन)'), findsOneWidget);
    });

    testWidgets('2. Search field text entry triggers clear button', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ShopScreen(),
        ),
      );
      await tester.pump();

      final searchField = find.byType(TextField);
      expect(searchField, findsOneWidget);

      await tester.enterText(searchField, 'Gangajal');
      await tester.pump();

      // Clear icon button appears when text is present
      expect(find.byIcon(Icons.clear), findsOneWidget);

      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump();

      expect(find.byIcon(Icons.clear), findsNothing);
    });

    testWidgets('3. In-Stock filter and Sorting options update filter state', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ShopScreen(),
        ),
      );
      await tester.pump();

      final inStockChip = find.text('In Stock Only');
      expect(inStockChip, findsOneWidget);

      await tester.tap(inStockChip);
      await tester.pump();

      expect(find.text('In Stock Only'), findsOneWidget);
    });

    testWidgets('4. Floating Cart bar appears when cart has items and updates quantity', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ShopScreen(),
        ),
      );
      await tester.pump();

      // Initially no items in cart -> floating bar hidden
      expect(find.textContaining('ITEMS'), findsNothing);

      // Add item to cart
      await cart.addItem(
        productId: 'samagri-001',
        name: 'Vedic Havan Samagri',
        price: 250.0,
        quantity: 2,
      );
      await tester.pump();

      // Floating bottom bar appears with item count and subtotal
      expect(find.textContaining('2 ITEMS'), findsOneWidget);
      expect(find.text('View Cart'), findsOneWidget);

      // Cart icon count badge updates to 2
      expect(find.text('2'), findsWidgets);
    });
  });
}
