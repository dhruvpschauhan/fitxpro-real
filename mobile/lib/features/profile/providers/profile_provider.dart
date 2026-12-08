import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/profile_repository.dart';

class ProfilePageData {
  final MemberProfileModel profile;
  final MembershipDetailModel? membership;
  final List<AnnouncementModel> announcements;

  const ProfilePageData({
    required this.profile,
    this.membership,
    required this.announcements,
  });
}

class ProfileDataNotifier extends AsyncNotifier<ProfilePageData> {
  @override
  Future<ProfilePageData> build() async {
    final username = ref.watch(
      authProvider.select((s) => s.isAuthenticated ? s.username : null),
    );
    if (username == null) {
      return const ProfilePageData(
        profile: MemberProfileModel(
          id: '',
          username: '',
          fullName: '',
          email: '',
          role: 'member',
          isActive: false,
        ),
        announcements: [],
      );
    }
    return _load();
  }

  Future<ProfilePageData> _load() async {
    final repo = ref.read(profileRepositoryProvider);
    final results = await Future.wait([
      repo.getProfile(),
      repo.getMembership().catchError((_) => null),
      repo.getAnnouncements().catchError((_) => <AnnouncementModel>[]),
    ]);
    return ProfilePageData(
      profile: results[0] as MemberProfileModel,
      membership: results[1] as MembershipDetailModel?,
      announcements: results[2] as List<AnnouncementModel>,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  void updateLocalProfile({
    required String fullName,
    required String email,
    required String phone,
  }) {
    final cur = state.value;
    if (cur == null) return;
    state = AsyncData(
      ProfilePageData(
        profile: cur.profile.copyWith(
          fullName: fullName,
          email: email,
          phone: phone,
        ),
        membership: cur.membership,
        announcements: cur.announcements,
      ),
    );
  }
}

final profileDataProvider =
    AsyncNotifierProvider<ProfileDataNotifier, ProfilePageData>(
  ProfileDataNotifier.new,
);

final announcementsProvider = FutureProvider<List<AnnouncementModel>>((ref) async {
  final username = ref.watch(
    authProvider.select((s) => s.isAuthenticated ? s.username : null),
  );
  if (username == null) return [];
  return ref.read(profileRepositoryProvider).getAnnouncements();
});
