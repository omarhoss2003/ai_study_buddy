import 'dart:async';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../models/user_subscription.dart';

/// Billing Service - Handles in-app purchases and subscription management
class BillingService {
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  late StreamSubscription<List<PurchaseDetails>> _subscription;

  // Product IDs (must match Google Play Console / App Store Connect)
  static const String premiumMonthlyProductId = 'study_ai_premium_monthly';
  static const String premiumYearlyProductId = 'study_ai_premium_yearly';

  // Available products
  List<ProductDetails> _products = [];
  bool _isAvailable = false;
  bool _purchasePending = false;

  // Callbacks
  Function(UserSubscription)? onSubscriptionUpdated;
  Function(String)? onError;

  /// Initialize billing service
  Future<void> initialize() async {
    // Check if in-app purchase is available
    _isAvailable = await _inAppPurchase.isAvailable();

    if (!_isAvailable) {
      onError?.call('In-app purchases are not available on this device');
      return;
    }

    // Set up Android-specific configuration (Billing Library v7)
    // Note: Pending purchases are automatically enabled in newer versions
    // No explicit call needed for in_app_purchase 3.2.3+

    // Listen to purchase updates
    _subscription = _inAppPurchase.purchaseStream.listen(
      _onPurchaseUpdate,
      onDone: _onPurchaseDone,
      onError: _onPurchaseError,
    );

    // Load available products
    await _loadProducts();

    // Restore previous purchases
    await restorePurchases();
  }

  /// Load available products from store
  Future<void> _loadProducts() async {
    const productIds = <String>{
      premiumMonthlyProductId,
      premiumYearlyProductId,
    };

    try {
      final response = await _inAppPurchase.queryProductDetails(productIds);

      if (response.error != null) {
        onError?.call('Failed to load products: ${response.error!.message}');
        return;
      }

      _products = response.productDetails;
    } catch (e) {
      onError?.call('Failed to load products: $e');
    }
  }

  /// Get available products
  List<ProductDetails> get products => _products;

  /// Check if billing is available
  bool get isAvailable => _isAvailable;

  /// Check if a purchase is pending
  bool get isPurchasePending => _purchasePending;

  /// Purchase a subscription
  Future<void> purchaseSubscription(String productId) async {
    if (!_isAvailable) {
      onError?.call('In-app purchases are not available');
      return;
    }

    final product = _products.firstWhere(
      (p) => p.id == productId,
      orElse: () => throw Exception('Product not found: $productId'),
    );

    final purchaseParam = PurchaseParam(productDetails: product);

    try {
      _purchasePending = true;
      await _inAppPurchase.buyNonConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      _purchasePending = false;
      onError?.call('Purchase failed: $e');
    }
  }

  /// Restore previous purchases
  Future<void> restorePurchases() async {
    if (!_isAvailable) return;

    try {
      await _inAppPurchase.restorePurchases();
    } catch (e) {
      onError?.call('Failed to restore purchases: $e');
    }
  }

  /// Handle purchase updates
  void _onPurchaseUpdate(List<PurchaseDetails> purchaseDetailsList) {
    for (var purchaseDetails in purchaseDetailsList) {
      _handlePurchase(purchaseDetails);
    }
  }

  /// Handle individual purchase
  Future<void> _handlePurchase(PurchaseDetails purchaseDetails) async {
    if (purchaseDetails.status == PurchaseStatus.pending) {
      _purchasePending = true;
    } else {
      _purchasePending = false;

      if (purchaseDetails.status == PurchaseStatus.error) {
        onError?.call('Purchase error: ${purchaseDetails.error?.message}');
      } else if (purchaseDetails.status == PurchaseStatus.purchased ||
          purchaseDetails.status == PurchaseStatus.restored) {
        // Verify purchase on backend (in production)
        final isValid = await _verifyPurchase(purchaseDetails);

        if (isValid) {
          // Update subscription status
          final subscription = _createSubscriptionFromPurchase(purchaseDetails);
          onSubscriptionUpdated?.call(subscription);
        } else {
          onError?.call('Purchase verification failed');
        }
      }

      // Complete the purchase
      if (purchaseDetails.pendingCompletePurchase) {
        await _inAppPurchase.completePurchase(purchaseDetails);
      }
    }
  }

  /// Verify purchase (should be done on backend in production)
  Future<bool> _verifyPurchase(PurchaseDetails purchaseDetails) async {
    // TODO: Implement server-side purchase verification
    // For now, we'll trust the client-side verification
    // In production, ALWAYS verify purchases on your backend server

    // Example verification steps:
    // 1. Send purchase token to your backend
    // 2. Backend verifies with Google Play / App Store
    // 3. Backend updates user's subscription in database
    // 4. Backend returns success/failure

    return true;
  }

  /// Create subscription object from purchase details
  UserSubscription _createSubscriptionFromPurchase(
    PurchaseDetails purchaseDetails,
  ) {
    final now = DateTime.now();
    final productId = purchaseDetails.productID;

    // Determine subscription duration based on product ID
    Duration duration;
    if (productId.contains('monthly')) {
      duration = const Duration(days: 30);
    } else if (productId.contains('yearly')) {
      duration = const Duration(days: 365);
    } else {
      duration = const Duration(days: 30); // Default
    }

    return UserSubscription(
      userId: 'local_user', // TODO: Replace with actual user ID
      tier: SubscriptionTier.premium,
      subscriptionStart: now,
      subscriptionEnd: now.add(duration),
      isActive: true,
      lastResetDate: now,
    );
  }

  /// Check if user has active subscription
  Future<bool> hasActiveSubscription() async {
    // TODO: Implement proper subscription check
    // This should query your backend or local storage
    return false;
  }

  /// Cancel subscription
  Future<void> cancelSubscription() async {
    // Note: Cancellation is handled through Google Play Store / App Store
    // This method should inform the user how to cancel
    onError?.call(
      'To cancel your subscription, please visit your device settings:\n'
      '• Android: Google Play Store > Subscriptions\n'
      '• iOS: Settings > Apple ID > Subscriptions',
    );
  }

  /// Handle purchase stream completion
  void _onPurchaseDone() {
    _subscription.cancel();
  }

  /// Handle purchase stream errors
  void _onPurchaseError(dynamic error) {
    onError?.call('Purchase stream error: $error');
  }

  /// Dispose of resources
  void dispose() {
    _subscription.cancel();
  }
}

/// Helper class for product information
class ProductInfo {
  final String id;
  final String title;
  final String description;
  final String price;
  final String currencyCode;

  ProductInfo({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.currencyCode,
  });

  factory ProductInfo.fromProductDetails(ProductDetails details) {
    return ProductInfo(
      id: details.id,
      title: details.title,
      description: details.description,
      price: details.price,
      currencyCode: details.currencyCode,
    );
  }
}
