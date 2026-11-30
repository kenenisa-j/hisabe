import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';

class FeedbackModel {
  final String id;
  final String referenceId;
  final String category;
  final String subject;
  final String description;
  final int? rating;
  final String? attachmentData;
  final String status;
  final String? adminResponse;
  final DateTime createdAt;

  const FeedbackModel({
    required this.id,
    required this.referenceId,
    required this.category,
    required this.subject,
    required this.description,
    this.rating,
    this.attachmentData,
    this.status = 'New',
    this.adminResponse,
    required this.createdAt,
  });

  factory FeedbackModel.fromJson(Map<String, dynamic> json) {
    return FeedbackModel(
      id: json['id']?.toString() ?? '',
      referenceId: json['reference_id']?.toString() ?? json['referenceId']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Other',
      subject: json['subject']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      rating: json['rating'] != null ? (json['rating'] as num).toInt() : null,
      attachmentData: json['attachment_data']?.toString(),
      status: json['status']?.toString() ?? 'New',
      adminResponse: json['admin_response']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class FeedbackRepository {
  final ApiClient _apiClient;
  static final List<FeedbackModel> _cachedHistory = [];

  FeedbackRepository(this._apiClient);

  Future<String> submitFeedback({
    required String category,
    required String subject,
    required String description,
    int? rating,
    String? attachmentData,
  }) async {
    final response = await _apiClient.post(
      '/feedback',
      data: {
        'category': category.trim(),
        'subject': subject.trim(),
        'description': description.trim(),
        if (rating != null) 'rating': rating,
        if (attachmentData != null && attachmentData.trim().isNotEmpty)
          'attachmentData': attachmentData.trim(),
      },
    );

    final data = (response['data'] as Map<String, dynamic>?) ?? response;
    final refId = data['referenceId']?.toString() ?? 'HSB-FB';

    // Optimistically cache locally
    _cachedHistory.insert(
      0,
      FeedbackModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        referenceId: refId,
        category: category,
        subject: subject,
        description: description,
        rating: rating,
        attachmentData: attachmentData,
        status: 'New',
        createdAt: DateTime.now(),
      ),
    );

    return refId;
  }

  Future<List<FeedbackModel>> getFeedbackHistory({String? category}) async {
    try {
      final response = await _apiClient.get(
        '/feedback',
        queryParameters: {
          if (category != null && category != 'All') 'category': category,
        },
      );

      final list = response['data'] as List<dynamic>? ?? [];
      final parsed = list
          .map((json) => FeedbackModel.fromJson(json as Map<String, dynamic>))
          .toList();
      _cachedHistory.clear();
      _cachedHistory.addAll(parsed);
      return parsed;
    } catch (_) {
      // Return cached submissions if offline
      if (_cachedHistory.isNotEmpty) {
        if (category != null && category != 'All') {
          return _cachedHistory.where((f) => f.category == category).toList();
        }
        return List.from(_cachedHistory);
      }
      rethrow;
    }
  }
}

final feedbackRepositoryProvider = Provider<FeedbackRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return FeedbackRepository(client);
});
