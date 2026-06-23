import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../features/auth/domain/entities/user_entity.dart';
import '../../../../features/auth/data/models/user_model.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';

final providerDetailsProvider = StreamProvider.family<UserEntity, String>((
  ref,
  uid,
) {
  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) => UserModel.fromFirestore(doc));
});

final providerReviewsProvider =
    StreamProvider.family<List<Map<String, dynamic>>, String>((ref, uid) {
      return FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('reviews')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
    });

class ServiceProviderDetailPage extends ConsumerStatefulWidget {
  final String providerId;
  const ServiceProviderDetailPage({super.key, required this.providerId});

  @override
  ConsumerState<ServiceProviderDetailPage> createState() =>
      _ServiceProviderDetailPageState();
}

class _ServiceProviderDetailPageState
    extends ConsumerState<ServiceProviderDetailPage> {
  Future<void> _contactProvider(String phone) async {
    if (phone.isEmpty) return;
    final Uri url = Uri.parse('tel:$phone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  void _showAddReviewDialog(UserEntity provider) {
    int rating = 5;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Rate & Review',
                style: TextStyle(color: AppTheme.textPrimary),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        icon: Icon(
                          index < rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 32,
                        ),
                        onPressed: () => setState(() => rating = index + 1),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Share your experience...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (commentController.text.trim().isEmpty) return;
                    final client = ref.read(currentUserProvider).valueOrNull;
                    if (client == null) return;

                    final reviewRef =
                        FirebaseFirestore.instance
                            .collection('users')
                            .doc(provider.uid)
                            .collection('reviews')
                            .doc();

                    await reviewRef.set({
                      'id': reviewRef.id,
                      'clientId': client.uid,
                      'clientName': client.fullName,
                      'rating': rating,
                      'comment': commentController.text.trim(),
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                    // Update average rating
                    final currentTotalReviews = provider.totalReviews ?? 0;
                    final currentRating = provider.rating ?? 0.0;

                    final newTotalReviews = currentTotalReviews + 1;
                    final newRating =
                        ((currentRating * currentTotalReviews) + rating) /
                        newTotalReviews;

                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(provider.uid)
                        .update({
                          'rating': newRating,
                          'totalReviews': newTotalReviews,
                        });

                    if (mounted) Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.energyOrange,
                  ),
                  child: const Text(
                    'Submit',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final providerAsync = ref.watch(providerDetailsProvider(widget.providerId));
    final reviewsAsync = ref.watch(providerReviewsProvider(widget.providerId));

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          'Provider Profile',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(color: Colors.black.withValues(alpha: 0.2)),
          ),
        ),
      ),
      body: providerAsync.when(
        loading:
            () => const Center(
              child: CircularProgressIndicator(color: AppTheme.energyOrange),
            ),
        error:
            (e, st) => Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(
                  'Error loading provider: $e',
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
        data: (provider) {
          final rating = provider.rating ?? 0.0;
          final reviewsCount = provider.totalReviews ?? 0;
          final services = provider.servicesOffered ?? [];

          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Profile Banner
                Container(
                  color: Colors.white.withValues(alpha: 0.9),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: AppTheme.solarBlue.withValues(
                          alpha: 0.1,
                        ),
                        backgroundImage:
                            provider.photoUrl != null
                                ? NetworkImage(provider.photoUrl!)
                                : null,
                        child:
                            provider.photoUrl == null
                                ? const Icon(
                                  Icons.person,
                                  size: 50,
                                  color: AppTheme.solarBlue,
                                )
                                : null,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        provider.fullName,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            '${rating.toStringAsFixed(1)} ($reviewsCount reviews)',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: () => _contactProvider(provider.phone),
                          icon: const Icon(Icons.phone, color: Colors.white),
                          label: const Text(
                            'Contact Now',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.energyOrange,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Details Section
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Experience',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          (provider.experience != null &&
                                  provider.experience!.isNotEmpty)
                              ? provider.experience!
                              : 'No experience details provided yet.',
                          style: TextStyle(
                            fontSize: 14,
                            color:
                                (provider.experience != null &&
                                        provider.experience!.isNotEmpty)
                                    ? AppTheme.textPrimary
                                    : Colors.grey.shade600,
                            fontStyle:
                                (provider.experience != null &&
                                        provider.experience!.isNotEmpty)
                                    ? FontStyle.normal
                                    : FontStyle.italic,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      const Text(
                        'Services Offered',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (services.isNotEmpty)
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children:
                              services
                                  .map(
                                    (service) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.solarBlueMid,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        service,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'No specific services listed yet.',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      const SizedBox(height: 24),

                      // Reviews Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Client Reviews',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _showAddReviewDialog(provider),
                            icon: const Icon(
                              Icons.rate_review,
                              color: AppTheme.goldenYellow,
                            ),
                            label: const Text(
                              'Write a Review',
                              style: TextStyle(color: AppTheme.goldenYellow),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      reviewsAsync.when(
                        loading:
                            () => const CircularProgressIndicator(
                              color: AppTheme.energyOrange,
                            ),
                        error:
                            (e, _) => Text(
                              'Error loading reviews: $e',
                              style: const TextStyle(color: Colors.red),
                            ),
                        data: (reviews) {
                          if (reviews.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Text(
                                'No reviews yet. Be the first to review!',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppTheme.textSecondary),
                              ),
                            );
                          }
                          return Column(
                            children:
                                reviews.map((review) {
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              review['clientName'] ??
                                                  'Anonymous',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Row(
                                              children: List.generate(5, (
                                                index,
                                              ) {
                                                return Icon(
                                                  index <
                                                          (review['rating'] ??
                                                              0)
                                                      ? Icons.star
                                                      : Icons.star_border,
                                                  size: 16,
                                                  color: Colors.amber,
                                                );
                                              }),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          review['comment'] ?? '',
                                          style: TextStyle(
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
