import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/storage/token_storage.dart';
import '../../data/feedback_repository.dart';

class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key});

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedCategory = 'Report a Problem';
  int _selectedRating = 5;
  String? _attachedImageBase64;
  String? _attachedImageName;
  bool _isLoading = false;
  String? _successReferenceId;

  int? _appRating;
  bool _isRatingSubmitting = false;
  static const String _storageKeyAppRating = 'user_app_rating_stars';

  @override
  void initState() {
    super.initState();
    _loadSavedRating();
  }

  Future<void> _loadSavedRating() async {
    try {
      final tokenStorage = ref.read(tokenStorageProvider);
      final saved = await tokenStorage.read(_storageKeyAppRating);
      if (saved != null) {
        final parsed = int.tryParse(saved);
        if (parsed != null && parsed >= 1 && parsed <= 5 && mounted) {
          setState(() {
            _appRating = parsed;
          });
        }
      }
    } catch (_) {}
  }

  void _submitQuickRating(int rating) {
    // 1. Update UI state instantly
    setState(() {
      _appRating = rating;
      _isRatingSubmitting = false;
    });

    // 2. Persist locally immediately
    final tokenStorage = ref.read(tokenStorageProvider);
    tokenStorage.write(_storageKeyAppRating, rating.toString()).catchError((_) {});

    // 3. Show instant confirmation toast
    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xFFF59E0B)),
              const SizedBox(width: 8),
              Text('Thank you! You gave HISABE $rating stars! ⭐️'),
            ],
          ),
          backgroundColor: const Color(0xFF0D5C3A),
          duration: const Duration(seconds: 3),
        ),
      );
    }

    // 4. Send to server in the background without blocking the UI
    ref.read(feedbackRepositoryProvider).submitFeedback(
      category: 'Share My Experience',
      subject: 'In-App Rating: $rating Stars',
      description: 'User rated HISABE $rating out of 5 stars via quick rating widget.',
      rating: rating,
    ).catchError((_) => 'HSB-FB-RATING');
  }

  void _openContactSupportSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final sheetBg = isDark ? const Color(0xFF1E293B) : Colors.white;
        final textCol = isDark ? Colors.white : AppColors.textPrimary;
        final subCol = isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;
        final borderCol = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

        return Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: borderCol,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.headset_mic_rounded, color: Color(0xFF0D5C3A), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Contact Support',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textCol),
                        ),
                        Text(
                          'We are here to assist you anytime.',
                          style: TextStyle(fontSize: 12, color: subCol),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: subCol),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Option 1: Email
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderCol),
                ),
                child: ListTile(
                  leading: const Icon(Icons.email_outlined, color: Color(0xFF3B82F6), size: 24),
                  title: Text(
                    'support@hisabe.com',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textCol),
                  ),
                  subtitle: Text('Email our dedicated support team', style: TextStyle(fontSize: 11.5, color: subCol)),
                  trailing: TextButton(
                    onPressed: () {
                      Clipboard.setData(const ClipboardData(text: 'support@hisabe.com'));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Email copied to clipboard!')),
                      );
                    },
                    child: const Text('Copy', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Option 2: Telegram
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderCol),
                ),
                child: ListTile(
                  leading: const Icon(Icons.send_rounded, color: Color(0xFF0284C7), size: 24),
                  title: Text(
                    '@hisabesupport',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textCol),
                  ),
                  subtitle: Text('Direct chat on Telegram messenger', style: TextStyle(fontSize: 11.5, color: subCol)),
                  trailing: TextButton(
                    onPressed: () {
                      Clipboard.setData(const ClipboardData(text: '@hisabesupport'));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Telegram handle copied to clipboard!')),
                      );
                    },
                    child: const Text('Copy', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Option 3: Send Message in app
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D5C3A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _openFeedbackSheet('Report a Problem');
                  },
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: const Text('Submit In-App Support Ticket', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openFeedbackHistorySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final sheetBg = isDark ? const Color(0xFF1E293B) : Colors.white;
        final textCol = isDark ? Colors.white : AppColors.textPrimary;
        final subCol = isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;
        final borderCol = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          builder: (context, scrollCtrl) {
            return Container(
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Grab handle & title
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                    child: Column(
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: borderCol,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.history_rounded, color: Color(0xFF0D5C3A), size: 20),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'My Feedback & Tickets',
                                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: textCol),
                                  ),
                                  Text(
                                    'Track submitted feedback and developer replies',
                                    style: TextStyle(fontSize: 11.5, color: subCol),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close_rounded, color: subCol),
                              onPressed: () => Navigator.of(ctx).pop(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: borderCol),

                  // History list with FutureBuilder
                  Expanded(
                    child: StatefulBuilder(
                      builder: (context, setListState) {
                        return FutureBuilder<List<FeedbackModel>>(
                          future: ref.read(feedbackRepositoryProvider).getFeedbackHistory(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(color: Color(0xFF0D5C3A)),
                              );
                            }

                            if (snapshot.hasError) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.error_outline_rounded, color: Colors.orange, size: 40),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Could not load feedback history',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: textCol),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Please check your connection and tap below to retry.',
                                        style: TextStyle(fontSize: 12, color: subCol),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF0D5C3A),
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                        ),
                                        onPressed: () {
                                          setListState(() {});
                                        },
                                        icon: const Icon(Icons.refresh_rounded, size: 18),
                                        label: const Text('Try Again', style: TextStyle(fontWeight: FontWeight.bold)),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                        final items = snapshot.data ?? [];
                        if (items.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF10B981).withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.inbox_rounded, color: Color(0xFF0D5C3A), size: 36),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'No Feedback Yet',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textCol),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'When you submit an issue, idea, or rating, your submissions and their status will appear here.',
                                    style: TextStyle(fontSize: 12.5, color: subCol),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        final dateFormat = DateFormat('MMM d, yyyy • h:mm a');

                        return ListView.separated(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          itemCount: items.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final item = items[index];

                            Color statusColor = const Color(0xFF3B82F6);
                            Color statusBg = const Color(0xFFDBEAFE);
                            if (item.status == 'Resolved') {
                              statusColor = const Color(0xFF16A34A);
                              statusBg = const Color(0xFFDCFCE7);
                            } else if (item.status == 'In Review') {
                              statusColor = const Color(0xFFD97706);
                              statusBg = const Color(0xFFFEF3C7);
                            }

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: borderCol),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Top row: Ref ID & Status Badge
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          item.referenceId,
                                          style: TextStyle(
                                            fontFamily: 'monospace',
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11,
                                            color: textCol,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: statusBg,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          item.status,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10.5,
                                            color: statusColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),

                                  // Subject
                                  Text(
                                    item.subject,
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textCol),
                                  ),
                                  const SizedBox(height: 4),

                                  // Description
                                  Text(
                                    item.description,
                                    style: TextStyle(fontSize: 12.5, color: subCol, height: 1.35),
                                  ),
                                  const SizedBox(height: 8),

                                  // Category, Rating & Date
                                  Row(
                                    children: [
                                      Text(
                                        item.category,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0D5C3A),
                                        ),
                                      ),
                                      if (item.rating != null) ...[
                                        const SizedBox(width: 8),
                                        Row(
                                          children: List.generate(
                                            item.rating!,
                                            (_) => const Icon(Icons.star_rounded, size: 13, color: Color(0xFFF59E0B)),
                                          ),
                                        ),
                                      ],
                                      const Spacer(),
                                      Text(
                                        dateFormat.format(item.createdAt),
                                        style: TextStyle(fontSize: 10.5, color: subCol),
                                      ),
                                    ],
                                  ),

                                  // Admin Reply if present
                                  if (item.adminResponse != null && item.adminResponse!.trim().isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF10B981).withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                                      ),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Icon(Icons.reply_rounded, color: Color(0xFF0D5C3A), size: 16),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  'HISABE Support Response:',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 11.5,
                                                    color: Color(0xFF0D5C3A),
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  item.adminResponse!,
                                                  style: TextStyle(fontSize: 12, color: textCol),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  final List<Map<String, dynamic>> _categories = [
    {
      'title': 'Report a Problem',
      'subtitle': 'Tell us when something isn\'t working correctly.',
      'icon': Icons.bug_report_rounded,
      'color': const Color(0xFFEF4444),
    },
    {
      'title': 'Suggest an Idea',
      'subtitle': 'Share a feature or improvement you would like.',
      'icon': Icons.lightbulb_rounded,
      'color': const Color(0xFF10B981),
    },
    {
      'title': 'Share My Experience',
      'subtitle': 'Tell us what you think about HISABE.',
      'icon': Icons.star_rounded,
      'color': const Color(0xFF8B5CF6),
    },
    {
      'title': 'Other',
      'subtitle': 'Any other comments or questions.',
      'icon': Icons.chat_bubble_outline_rounded,
      'color': const Color(0xFF3B82F6),
    },
  ];

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 75,
      );

      if (image != null) {
        final bytes = await File(image.path).readAsBytes();
        setState(() {
          _attachedImageBase64 = base64Encode(bytes);
          _attachedImageName = image.name;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not attach screenshot.')),
        );
      }
    }
  }

  Future<void> _submitFeedback() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final repo = ref.read(feedbackRepositoryProvider);
      final refId = await repo.submitFeedback(
        category: _selectedCategory,
        subject: _subjectController.text.trim(),
        description: _descriptionController.text.trim(),
        rating: _selectedRating > 0 ? _selectedRating : null,
        attachmentData: _attachedImageBase64,
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
          _successReferenceId = refId;
          _subjectController.clear();
          _descriptionController.clear();
          _attachedImageBase64 = null;
          _attachedImageName = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit feedback: $e'),
            backgroundColor: AppColors.expense,
          ),
        );
      }
    }
  }

  void _openFeedbackSheet(String category) {
    setState(() {
      _selectedCategory = category;
      _successReferenceId = null;
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final sheetBg = isDark ? const Color(0xFF1E293B) : Colors.white;
            final textCol = isDark ? Colors.white : AppColors.textPrimary;
            final subCol = isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;
            final borderCol = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

            return Container(
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Drag handle
                      Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          decoration: BoxDecoration(
                            color: borderCol,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              _selectedCategory,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: textCol,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Rating Stars (1-5)
                      Text(
                        'Rating (Optional)',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textCol),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: List.generate(5, (index) {
                          final star = index + 1;
                          return IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: Icon(
                              star <= _selectedRating ? Icons.star_rounded : Icons.star_outline_rounded,
                              color: const Color(0xFFF59E0B),
                              size: 32,
                            ),
                            onPressed: () {
                              setSheetState(() => _selectedRating = star);
                              setState(() => _selectedRating = star);
                            },
                          );
                        }),
                      ),
                      const SizedBox(height: 14),

                      // Subject
                      Text(
                        'Subject',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textCol),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _subjectController,
                        style: TextStyle(color: textCol),
                        decoration: InputDecoration(
                          hintText: 'Brief summary of your feedback',
                          hintStyle: TextStyle(color: subCol),
                          filled: true,
                          fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: borderCol),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Subject is required';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Description
                      Text(
                        'Description',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textCol),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 4,
                        style: TextStyle(color: textCol),
                        decoration: InputDecoration(
                          hintText: 'Please describe in detail what happened or what you suggest...',
                          hintStyle: TextStyle(color: subCol),
                          filled: true,
                          fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: borderCol),
                          ),
                          contentPadding: const EdgeInsets.all(14),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Description is required';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Screenshot attachment option
                      Row(
                        children: [
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: borderCol),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () async {
                              await _pickImage();
                              setSheetState(() {});
                            },
                            icon: const Icon(Icons.attach_file_rounded, size: 18),
                            label: const Text('Add Screenshot'),
                          ),
                          if (_attachedImageName != null) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _attachedImageName!,
                                style: TextStyle(fontSize: 11, color: subCol),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 16),
                              onPressed: () {
                                setSheetState(() {
                                  _attachedImageBase64 = null;
                                  _attachedImageName = null;
                                });
                                setState(() {
                                  _attachedImageBase64 = null;
                                  _attachedImageName = null;
                                });
                              },
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Privacy disclaimer
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.shield_outlined, color: Color(0xFF0D5C3A), size: 18),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Financial data, passwords, and SMS messages are never attached to feedback.',
                                style: TextStyle(fontSize: 11, color: Color(0xFF0D5C3A)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Submit button
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0D5C3A),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isLoading
                              ? null
                              : () async {
                                  Navigator.of(ctx).pop();
                                  await _submitFeedback();
                                },
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text('Submit Feedback', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textCol = isDark ? Colors.white : AppColors.textPrimary;
    final subCol = isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary;
    final borderCol = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          'Feedback & Suggestions',
          style: TextStyle(fontWeight: FontWeight.bold, color: textCol, fontSize: 18),
        ),
        backgroundColor: cardBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: textCol),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.history_rounded, color: textCol),
            tooltip: 'Feedback History',
            onPressed: _openFeedbackHistorySheet,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Hero Megaphone Graphic & Title
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.campaign_rounded,
                  color: Color(0xFF0D5C3A),
                  size: 40,
                ),
              ),
              const SizedBox(height: 14),

              Text(
                'We Value Your Feedback!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: textCol,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Help us improve HISABE. Share your thoughts, report issues, or suggest new features.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: subCol,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),

              // Success Banner if submitted
              if (_successReferenceId != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 36),
                      const SizedBox(height: 8),
                      const Text(
                        'Feedback Submitted Successfully!',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Reference ID: $_successReferenceId',
                        style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0D5C3A)),
                      ),
                    ],
                  ),
                ),
              ],

              // Feedback Category Cards (Photo 8 layout)
              ..._categories.map((cat) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderCol),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: (cat['color'] as Color).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(cat['icon'] as IconData, color: cat['color'] as Color, size: 24),
                    ),
                    title: Text(
                      cat['title'] as String,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: textCol),
                    ),
                    subtitle: Text(
                      cat['subtitle'] as String,
                      style: TextStyle(fontSize: 12, color: subCol),
                    ),
                    trailing: Icon(Icons.chevron_right_rounded, color: subCol),
                    onTap: () => _openFeedbackSheet(cat['title'] as String),
                  ),
                );
              }),

              // View Feedback History Action Chip
              Center(
                child: TextButton.icon(
                  onPressed: _openFeedbackHistorySheet,
                  style: TextButton.styleFrom(
                    foregroundColor: isDark ? const Color(0xFF4ADE80) : const Color(0xFF0D5C3A),
                  ),
                  icon: const Icon(Icons.history_rounded, size: 18),
                  label: const Text(
                    'View My Submitted Tickets & History',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Rate HISABE Card (Interactive Real-Time Rating)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderCol),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rate HISABE',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textCol),
                          ),
                          Text(
                            _appRating != null
                                ? 'You rated $_appRating / 5 ★ • Thank you!'
                                : 'Tap a star to rate your experience',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: _appRating != null ? FontWeight.bold : FontWeight.normal,
                              color: _appRating != null
                                  ? (isDark ? const Color(0xFF4ADE80) : const Color(0xFF0D5C3A))
                                  : subCol,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_isRatingSubmitting)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Color(0xFFF59E0B), strokeWidth: 2),
                      )
                    else
                      Row(
                        children: List.generate(5, (index) {
                          final starNum = index + 1;
                          final isFilled = _appRating != null && starNum <= _appRating!;

                          return InkWell(
                            onTap: () => _submitQuickRating(starNum),
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                              child: Icon(
                                isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                                color: isFilled
                                    ? const Color(0xFFF59E0B)
                                    : (isDark ? Colors.white38 : const Color(0xFFCBD5E1)),
                                size: 22,
                              ),
                            ),
                          );
                        }),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(child: Divider(color: borderCol)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('or', style: TextStyle(color: subCol, fontSize: 12)),
                  ),
                  Expanded(child: Divider(color: borderCol)),
                ],
              ),
              const SizedBox(height: 18),

              // Contact Support Button (Opens support options sheet)
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: cardBg,
                    side: BorderSide(color: borderCol),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _openContactSupportSheet,
                  icon: const Icon(Icons.headset_mic_outlined, size: 20, color: Color(0xFF0D5C3A)),
                  label: const Text(
                    'Contact Support',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D5C3A)),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Bottom Privacy Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, color: Color(0xFF0D5C3A), size: 16),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Your feedback is safe and helps us build a better HISABE for you. 💚',
                        style: TextStyle(fontSize: 11, color: Color(0xFF0D5C3A), fontWeight: FontWeight.w600),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
