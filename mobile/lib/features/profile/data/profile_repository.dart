import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

class MemberProfileModel {
  final String id;
  final String username;
  final String fullName;
  final String email;
  final String? phone;
  final String role;
  final bool isActive;

  const MemberProfileModel({
    required this.id,
    required this.username,
    required this.fullName,
    required this.email,
    this.phone,
    required this.role,
    required this.isActive,
  });

  factory MemberProfileModel.fromJson(Map<String, dynamic> json) {
    return MemberProfileModel(
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      role: json['role']?.toString() ?? 'member',
      isActive: json['is_active'] == true,
    );
  }

  MemberProfileModel copyWith({
    String? fullName,
    String? email,
    String? phone,
  }) {
    return MemberProfileModel(
      id: id,
      username: username,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role,
      isActive: isActive,
    );
  }
}

class MembershipDetailModel {
  final String id;
  final String planName;
  final String startDate;
  final String endDate;
  final String status;
  final int daysLeft;
  final double? amountPaid;
  final String? paymentMode;

  const MembershipDetailModel({
    required this.id,
    required this.planName,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.daysLeft,
    this.amountPaid,
    this.paymentMode,
  });

  factory MembershipDetailModel.fromJson(Map<String, dynamic> json) {
    return MembershipDetailModel(
      id: json['id']?.toString() ?? '',
      planName: json['plan_name']?.toString() ?? '',
      startDate: json['start_date']?.toString() ?? '',
      endDate: json['end_date']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      daysLeft: (json['days_left'] as num?)?.toInt() ?? 0,
      amountPaid: (json['amount_paid'] as num?)?.toDouble(),
      paymentMode: json['payment_mode']?.toString(),
    );
  }

  int get totalDays {
    final start = DateTime.tryParse(startDate);
    final end = DateTime.tryParse(endDate);
    if (start == null || end == null) return 30;
    final diff = end.difference(start).inDays;
    return diff > 0 ? diff : 1;
  }
}

class AnnouncementModel {
  final String id;
  final String title;
  final String body;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? expiresAt;

  const AnnouncementModel({
    required this.id,
    required this.title,
    required this.body,
    required this.isActive,
    this.createdAt,
    this.expiresAt,
  });

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) {
    return AnnouncementModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      isActive: json['is_active'] == true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
    );
  }
}

class ProfileRepository {
  final Dio _dio;
  ProfileRepository(this._dio);

  Future<MemberProfileModel> getProfile() async {
    final res = await _dio.get<Map<String, dynamic>>('/user/profile');
    return MemberProfileModel.fromJson(res.data ?? {});
  }

  Future<MembershipDetailModel?> getMembership() async {
    final res = await _dio.get<dynamic>('/user/membership');
    if (res.data == null) return null;
    return MembershipDetailModel.fromJson(
      Map<String, dynamic>.from(res.data as Map),
    );
  }

  Future<List<AnnouncementModel>> getAnnouncements() async {
    final res = await _dio.get<List<dynamic>>('/announcements/');
    final list = res.data ?? [];
    return list
        .map((e) => AnnouncementModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(dioProvider));
});
