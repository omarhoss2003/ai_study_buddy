import 'package:flutter/material.dart';
import '../models/user_subscription.dart';

/// Paywall Modal - Shows subscription options when user hits limits
class PaywallModal extends StatelessWidget {
  final String title;
  final String message;
  final UserSubscription? currentSubscription;
  final VoidCallback? onUpgrade;
  final VoidCallback? onDismiss;

  const PaywallModal({
    super.key,
    required this.title,
    required this.message,
    this.currentSubscription,
    this.onUpgrade,
    this.onDismiss,
  });

  /// Show paywall as a bottom sheet
  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    UserSubscription? currentSubscription,
    VoidCallback? onUpgrade,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PaywallModal(
        title: title,
        message: message,
        currentSubscription: currentSubscription,
        onUpgrade: onUpgrade,
        onDismiss: () => Navigator.pop(context),
      ),
    );
  }

  /// Show paywall as a dialog
  static Future<void> showDialog(
    BuildContext context, {
    required String title,
    required String message,
    UserSubscription? currentSubscription,
    VoidCallback? onUpgrade,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Paywall',
      pageBuilder: (context, animation, secondaryAnimation) {
        return PaywallModal(
          title: title,
          message: message,
          currentSubscription: currentSubscription,
          onUpgrade: onUpgrade,
          onDismiss: () => Navigator.pop(context),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Icon
            const Center(
              child: Icon(Icons.lock_outline, size: 64, color: Colors.amber),
            ),
            const SizedBox(height: 16),

            // Title
            Text(
              title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),

            // Message
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[700],
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Current usage info
            if (currentSubscription != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    _buildUsageRow(
                      context,
                      icon: Icons.upload_file,
                      label: 'Monthly Uploads',
                      used: currentSubscription!.monthlyUploadsUsed,
                      total: currentSubscription!.tier.maxMonthlyUploads,
                    ),
                    const SizedBox(height: 12),
                    _buildUsageRow(
                      context,
                      icon: Icons.style,
                      label: 'Flashcards Generated',
                      used: currentSubscription!.monthlyFlashcardsGenerated,
                      total: currentSubscription!.tier.maxFlashcardsPerNote,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Premium features
            _buildFeaturesList(),
            const SizedBox(height: 24),

            // Upgrade button
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                onUpgrade?.call();
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.workspace_premium),
                  SizedBox(width: 8),
                  Text(
                    'Upgrade to Premium',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Dismiss button
            TextButton(onPressed: onDismiss, child: const Text('Maybe Later')),
          ],
        ),
      ),
    );
  }

  Widget _buildUsageRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int used,
    required int total,
  }) {
    final isUnlimited = total == -1;
    final progress = isUnlimited ? 0.0 : (used / total).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: Colors.grey[700]),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 14, color: Colors.grey[700]),
              ),
            ),
            Text(
              isUnlimited ? 'Unlimited' : '$used / $total',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: progress,
          backgroundColor: Colors.grey[300],
          valueColor: AlwaysStoppedAnimation<Color>(
            progress > 0.8 ? Colors.red : Colors.blue,
          ),
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
        ),
      ],
    );
  }

  Widget _buildFeaturesList() {
    final features = SubscriptionTier.premium.features;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Premium Benefits:',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...features
            .take(4)
            .map(
              (feature) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 20,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        feature,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

/// Simple alert-style paywall
class SimplePaywall extends StatelessWidget {
  final String message;
  final VoidCallback? onUpgrade;

  const SimplePaywall({super.key, required this.message, this.onUpgrade});

  static Future<void> show(
    BuildContext context, {
    required String message,
    VoidCallback? onUpgrade,
  }) {
    return showDialog(
      context: context,
      builder: (context) =>
          SimplePaywall(message: message, onUpgrade: onUpgrade),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.lock, color: Colors.amber, size: 48),
      title: const Text('Premium Feature'),
      content: Text(message, textAlign: TextAlign.center),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            onUpgrade?.call();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.amber,
            foregroundColor: Colors.black,
          ),
          child: const Text('Upgrade'),
        ),
      ],
    );
  }
}
