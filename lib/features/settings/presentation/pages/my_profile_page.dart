import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/image_downscale.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

/// State entity for user profile.
class MyProfileData {
  final String fullName;
  final String email;
  final String phoneNumber;
  final String address;
  final double latitude;
  final double longitude;
  final Uint8List? avatarBytes;
  final Uint8List? bannerBytes;

  MyProfileData({
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.avatarBytes,
    this.bannerBytes,
  });

  MyProfileData copyWith({
    String? fullName,
    String? email,
    String? phoneNumber,
    String? address,
    double? latitude,
    double? longitude,
    Uint8List? avatarBytes,
    Uint8List? bannerBytes,
    bool clearAvatar = false,
    bool clearBanner = false,
  }) {
    return MyProfileData(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      avatarBytes: clearAvatar ? null : (avatarBytes ?? this.avatarBytes),
      bannerBytes: clearBanner ? null : (bannerBytes ?? this.bannerBytes),
    );
  }
}

/// Profile State Notifier — scoped PER LOGGED-IN USER.
class MyProfileNotifier extends StateNotifier<MyProfileData> {
  final String userId;

  MyProfileNotifier(
    this.userId, {
    required String initialName,
    required String initialEmail,
  }) : super(
         MyProfileData(
           fullName: initialName,
           email: initialEmail,
           phoneNumber: '',
           address: '',
           latitude: 24.8607,
           longitude: 67.0011,
         ),
       ) {
    _loadFromPrefs();
  }

  String get _nameKey => 'profile_name_$userId';
  String get _phoneKey => 'profile_phone_$userId';
  String get _addressKey => 'profile_address_$userId';
  String get _latKey => 'profile_lat_$userId';
  String get _lngKey => 'profile_lng_$userId';
  String get _avatarKey => 'profile_avatar_$userId';
  String get _bannerKey => 'profile_banner_$userId';

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // This load starts in the constructor, so the notifier can already be
      // disposed by the time prefs come back (open Profile, navigate away
      // before it resolves).
      //
      // The guard has to sit HERE, before the first `state` access: reading
      // `state` on a disposed StateNotifier throws just as writing it does, and
      // the guard used to sit below the five `state.` reads that follow — so it
      // was never reached, and the catch swallowed the throw as "Error loading
      // profile", leaving the page on its placeholder values.
      if (!mounted) return;

      final current = state;
      final name = prefs.getString(_nameKey) ?? current.fullName;
      final phone = prefs.getString(_phoneKey) ?? current.phoneNumber;
      final addr = prefs.getString(_addressKey) ?? current.address;
      final lat = prefs.getDouble(_latKey) ?? current.latitude;
      final lng = prefs.getDouble(_lngKey) ?? current.longitude;

      final avatarBase64 = prefs.getString(_avatarKey);
      final bannerBase64 = prefs.getString(_bannerKey);

      final avatarB = avatarBase64 != null ? base64Decode(avatarBase64) : null;
      final bannerB = bannerBase64 != null ? base64Decode(bannerBase64) : null;

      if (!mounted) return;
      state = MyProfileData(
        fullName: name,
        email: current.email,
        phoneNumber: phone,
        address: addr,
        latitude: lat,
        longitude: lng,
        avatarBytes: avatarB,
        bannerBytes: bannerB,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Error loading profile for $userId: $e');
    }
  }

  Future<void> saveProfile({
    required String fullName,
    required String phoneNumber,
    required String address,
    required double latitude,
    required double longitude,
  }) async {
    state = state.copyWith(
      fullName: fullName,
      phoneNumber: phoneNumber,
      address: address,
      latitude: latitude,
      longitude: longitude,
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_nameKey, fullName);
      await prefs.setString(_phoneKey, phoneNumber);
      await prefs.setString(_addressKey, address);
      await prefs.setDouble(_latKey, latitude);
      await prefs.setDouble(_lngKey, longitude);
    } catch (e) {
      if (kDebugMode) print('Error saving profile for $userId: $e');
    }
  }

  Future<void> updateAvatar(Uint8List bytes) async {
    state = state.copyWith(avatarBytes: bytes);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_avatarKey, base64Encode(bytes));
    } catch (e) {
      if (kDebugMode) print('Error saving avatar for $userId: $e');
    }
  }

  Future<void> updateBanner(Uint8List bytes) async {
    state = state.copyWith(bannerBytes: bytes);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_bannerKey, base64Encode(bytes));
    } catch (e) {
      if (kDebugMode) print('Error saving banner for $userId: $e');
    }
  }

  Future<void> removeAvatar() async {
    state = state.copyWith(clearAvatar: true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_avatarKey);
    } catch (e) {
      if (kDebugMode) print('Error removing avatar for $userId: $e');
    }
  }

  Future<void> removeBanner() async {
    state = state.copyWith(clearBanner: true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_bannerKey);
    } catch (e) {
      if (kDebugMode) print('Error removing banner for $userId: $e');
    }
  }
}

final myProfileProvider =
    StateNotifierProvider.family<MyProfileNotifier, MyProfileData, String>((
      ref,
      userId,
    ) {
      final user = ref.watch(authControllerProvider).valueOrNull;
      return MyProfileNotifier(
        userId,
        initialName: user?.fullName ?? 'User',
        initialEmail: user?.email ?? '',
      );
    });

const String _defaultBannerUrl =
    'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?q=80&w=1200';

enum _PhotoAction { view, change, remove }

class MyProfilePage extends ConsumerStatefulWidget {
  const MyProfilePage({super.key});

  @override
  ConsumerState<MyProfilePage> createState() => _MyProfilePageState();
}

class _MyProfilePageState extends ConsumerState<MyProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;

  double _lat = 24.8607;
  double _lng = 67.0011;
  bool _isSaving = false;
  String _userId = 'guest';

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).valueOrNull;
    _userId = user?.id ?? 'guest';
    final profile = ref.read(myProfileProvider(_userId));
    _nameCtrl = TextEditingController(text: profile.fullName);
    _phoneCtrl = TextEditingController(text: profile.phoneNumber);
    _addressCtrl = TextEditingController(text: profile.address);
    _lat = profile.latitude;
    _lng = profile.longitude;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  void _runPhotoAction(_PhotoAction action, bool isAvatar) {
    switch (action) {
      case _PhotoAction.view:
        _viewImage(isAvatar);
      case _PhotoAction.change:
        _pickImage(isAvatar);
      case _PhotoAction.remove:
        _removeImage(isAvatar);
    }
  }

  List<PopupMenuEntry<_PhotoAction>> _photoMenuItems({
    required bool isAvatar,
    required bool hasCustom,
  }) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final noun = isAvatar ? 'picture' : 'banner';
    return [
      PopupMenuItem(
        value: _PhotoAction.view,
        child: ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.visibility_rounded, size: 19),
          title: Text('View $noun'),
        ),
      ),
      PopupMenuItem(
        value: _PhotoAction.change,
        child: ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.upload_rounded, size: 19),
          title: Text('Change $noun'),
        ),
      ),
      PopupMenuItem(
        value: _PhotoAction.remove,
        enabled: hasCustom,
        child: ListTile(
          dense: true,
          enabled: hasCustom,
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            Icons.delete_outline_rounded,
            size: 19,
            color: hasCustom ? t.red : null,
          ),
          title: Text(
            'Remove $noun',
            style: TextStyle(color: hasCustom ? t.red : null),
          ),
        ),
      ),
    ];
  }

  void _viewImage(bool isAvatar) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final userId = ref.read(authControllerProvider).valueOrNull?.id ?? _userId;
    final profile = ref.read(myProfileProvider(userId));
    final bytes = isAvatar ? profile.avatarBytes : profile.bannerBytes;

    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.82),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close_rounded),
                color: Colors.white,
                tooltip: 'Close',
              ),
            ),
            const SizedBox(height: 4),
            Flexible(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(t.radiusLg),
                child: InteractiveViewer(
                  maxScale: 4,
                  child: bytes != null
                      ? Image.memory(bytes, fit: BoxFit.contain)
                      : (isAvatar
                            ? Image.asset(
                                'assets/images/school_logo.png',
                                fit: BoxFit.contain,
                              )
                            : Image.network(
                                _defaultBannerUrl,
                                fit: BoxFit.contain,
                              )),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              bytes == null
                  ? (isAvatar
                        ? 'Default profile picture'
                        : 'Default banner image')
                  : (isAvatar ? 'Your profile picture' : 'Your banner image'),
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _removeImage(bool isAvatar) async {
    final messenger = ScaffoldMessenger.of(context);
    final themeTokens = Theme.of(context).extension<AppTokens>()!;
    final ok = await ConfirmDialog.show(
      context,
      title: isAvatar ? 'Remove profile picture?' : 'Remove banner?',
      message: isAvatar
          ? 'Your profile picture goes back to the school logo. You can upload a new one at any time.'
          : 'Your banner goes back to the default image. You can upload a new one at any time.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!ok || !mounted) return;

    final userId = ref.read(authControllerProvider).valueOrNull?.id ?? _userId;
    final notifier = ref.read(myProfileProvider(userId).notifier);
    if (isAvatar) {
      await notifier.removeAvatar();
    } else {
      await notifier.removeBanner();
    }
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          isAvatar ? 'Profile picture removed.' : 'Banner removed.',
        ),
        backgroundColor: themeTokens.green,
      ),
    );
  }

  Future<void> _pickImage(bool isAvatar) async {
    final messenger = ScaffoldMessenger.of(context);
    final themeTokens = Theme.of(context).extension<AppTokens>()!;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      final picked = result?.files.singleOrNull?.bytes;
      if (picked != null) {
        // Cap the longest edge before storing. These bytes get base64-encoded
        // into SharedPreferences, which Android loads whole at startup — a raw
        // multi-megabyte camera photo there is a launch-time cost paid on every
        // run. An avatar drawn at 96 px gains nothing from a 4000 px original.
        final bytes = await downscaleImage(
          picked,
          maxEdge: isAvatar ? kAvatarMaxEdge : kBannerMaxEdge,
        );
        final userId =
            ref.read(authControllerProvider).valueOrNull?.id ?? _userId;
        if (isAvatar) {
          await ref
              .read(myProfileProvider(userId).notifier)
              .updateAvatar(bytes);
        } else {
          await ref
              .read(myProfileProvider(userId).notifier)
              .updateBanner(bytes);
        }
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                isAvatar
                    ? 'Profile picture updated successfully!'
                    : 'Banner updated successfully!',
              ),
              backgroundColor: themeTokens.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: $e'),
            backgroundColor: themeTokens.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final user = ref.watch(authControllerProvider).valueOrNull;
    final userId = user?.id ?? _userId;
    final profile = ref.watch(myProfileProvider(userId));

    return PageScaffold(
      title: 'My Profile',
      subtitle: 'Manage your personal information and photos.',
      breadcrumbs: const ['Settings', 'My Profile'],
      icon: Icons.person_rounded,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Banner + Avatar Card
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 220,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          PopupMenuButton<_PhotoAction>(
                            tooltip: 'Banner options',
                            padding: EdgeInsets.zero,
                            position: PopupMenuPosition.under,
                            itemBuilder: (_) => _photoMenuItems(
                              isAvatar: false,
                              hasCustom: profile.bannerBytes != null,
                            ),
                            onSelected: (a) => _runPhotoAction(a, false),
                            child: Container(
                              height: 180,
                              decoration: BoxDecoration(
                                color: t.navyMid,
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(12),
                                  topRight: Radius.circular(12),
                                ),
                                image: profile.bannerBytes != null
                                    ? DecorationImage(
                                        image: MemoryImage(
                                          profile.bannerBytes!,
                                        ),
                                        fit: BoxFit.cover,
                                      )
                                    : const DecorationImage(
                                        image: NetworkImage(_defaultBannerUrl),
                                        fit: BoxFit.cover,
                                      ),
                              ),
                              child: Stack(
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.black.withValues(alpha: 0.4),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 12,
                                    top: 12,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: 0.6,
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.photo_camera_rounded,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Change Banner',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 24,
                            bottom: 0,
                            child: Stack(
                              children: [
                                Container(
                                  width: 90,
                                  height: 90,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 4,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.1,
                                        ),
                                        blurRadius: 8,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: profile.avatarBytes != null
                                        ? Image.memory(
                                            profile.avatarBytes!,
                                            fit: BoxFit.cover,
                                          )
                                        : Image.asset(
                                            'assets/images/school_logo.png',
                                            fit: BoxFit.cover,
                                          ),
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Material(
                                    color: t.royal,
                                    shape: const CircleBorder(),
                                    clipBehavior: Clip.antiAlias,
                                    child: PopupMenuButton<_PhotoAction>(
                                      tooltip: 'Profile picture options',
                                      padding: EdgeInsets.zero,
                                      position: PopupMenuPosition.under,
                                      itemBuilder: (_) => _photoMenuItems(
                                        isAvatar: true,
                                        hasCustom: profile.avatarBytes != null,
                                      ),
                                      onSelected: (a) =>
                                          _runPhotoAction(a, true),
                                      child: const SizedBox(
                                        width: 30,
                                        height: 30,
                                        child: Icon(
                                          Icons.camera_alt_rounded,
                                          color: Colors.white,
                                          size: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.fullName.isEmpty
                                ? (user?.fullName ?? 'User')
                                : profile.fullName,
                            style: TextStyle(
                              color: t.text,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.email ?? profile.email,
                            style: TextStyle(
                              color: t.gray,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 2. Personal Information Card
              AppCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionHeader(
                      icon: Icons.badge_outlined,
                      title: 'Personal Information',
                      color: t.royal,
                    ),
                    const SizedBox(height: 20),
                    // Row 1: Full name + Email (equal width)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Full name *',
                              hintText: 'Enter your full name',
                              prefixIcon: Icon(Icons.person_outline, size: 20),
                            ),
                            validator: (value) =>
                                (value == null || value.trim().isEmpty)
                                ? 'Full name is required'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: TextFormField(
                            initialValue: user?.email ?? profile.email,
                            enabled: false,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.mail_outline, size: 20),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // Row 2: Phone number + Address (equal width)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _phoneCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Phone number',
                              hintText: 'e.g. +92 300 0000000',
                              prefixIcon: Icon(Icons.phone_outlined, size: 20),
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: TextFormField(
                            controller: _addressCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Address',
                              hintText: 'Enter your address',
                              prefixIcon: Icon(
                                Icons.location_on_outlined,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 3. Map Location Card
              AppCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _SectionHeader(
                          icon: Icons.map_outlined,
                          title: 'Map Location',
                          color: t.royal,
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _lat = 24.8138;
                              _lng = 67.0300;
                              _addressCtrl.text =
                                  'Clifton, Karachi, Sindh, Pakistan';
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text(
                                  'Location detected: Clifton, Karachi',
                                ),
                                backgroundColor: t.royal,
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: t.royal.withValues(alpha: 0.5),
                            ),
                            foregroundColor: t.royal,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          icon: const Icon(Icons.my_location_rounded, size: 14),
                          label: const Text(
                            'Get my location',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap anywhere on the map to drop your location pin.',
                      style: TextStyle(color: t.gray, fontSize: 12.5),
                    ),
                    const SizedBox(height: 16),
                    KarachiMap(
                      latitude: _lat,
                      longitude: _lng,
                      onLocationChanged: (newLat, newLng) {
                        setState(() {
                          _lat = newLat;
                          _lng = newLng;
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FilledButton(
                    onPressed: _isSaving
                        ? null
                        : () async {
                            if (!_formKey.currentState!.validate()) return;
                            final messenger = ScaffoldMessenger.of(context);
                            final greenColor = t.green;
                            setState(() => _isSaving = true);
                            try {
                              await ref
                                  .read(
                                    myProfileProvider(
                                      user?.id ?? _userId,
                                    ).notifier,
                                  )
                                  .saveProfile(
                                    fullName: _nameCtrl.text.trim(),
                                    phoneNumber: _phoneCtrl.text.trim(),
                                    address: _addressCtrl.text.trim(),
                                    latitude: _lat,
                                    longitude: _lng,
                                  );

                              await ref
                                  .read(authControllerProvider.notifier)
                                  .updateProfile(
                                    fullName: _nameCtrl.text.trim(),
                                    email: user?.email ?? profile.email,
                                  );

                              if (mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                      'Profile changes saved successfully!',
                                    ),
                                    backgroundColor: greenColor,
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) setState(() => _isSaving = false);
                            }
                          },
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.0,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save changes'),
                  ),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small icon + title header used for each card section.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.color,
  });

  final IconData icon;
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: t.text,
          ),
        ),
      ],
    );
  }
}

/// Interactive OpenStreetMap widget — NO external packages.
///
/// Renders real OSM raster tiles over the network using slippy-map math,
/// supports tap-to-drop-pin and zoom in/out. The pin always sits at the
/// current [latitude]/[longitude], which is the map center.
class KarachiMap extends StatefulWidget {
  final double latitude;
  final double longitude;
  final void Function(double lat, double lng) onLocationChanged;

  const KarachiMap({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.onLocationChanged,
  });

  @override
  State<KarachiMap> createState() => _KarachiMapState();
}

class _KarachiMapState extends State<KarachiMap> {
  static const double _tileSize = 256;
  int _zoom = 12;

  // --- Slippy-map projection helpers ---
  double _lngToTileX(double lng, int z) => (lng + 180.0) / 360.0 * (1 << z);

  double _latToTileY(double lat, int z) {
    final latRad = lat * math.pi / 180.0;
    return (1 -
            math.log(math.tan(latRad) + 1 / math.cos(latRad)) / math.pi) /
        2 *
        (1 << z);
  }

  double _tileXToLng(double x, int z) => x / (1 << z) * 360.0 - 180.0;

  double _tileYToLat(double y, int z) {
    final n = math.pi - 2 * math.pi * y / (1 << z);
    return 180.0 / math.pi * math.atan(0.5 * (math.exp(n) - math.exp(-n)));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 320,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: t.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            const height = 320.0;
            final z = _zoom;
            final n = 1 << z;

            // Center tile (fractional) for the current coordinates.
            final centerX = _lngToTileX(widget.longitude, z);
            final centerY = _latToTileY(widget.latitude, z);

            // World-pixel origin of the viewport's top-left corner.
            final originX = centerX * _tileSize - width / 2;
            final originY = centerY * _tileSize - height / 2;

            final firstTileX = (originX / _tileSize).floor();
            final firstTileY = (originY / _tileSize).floor();
            final lastTileX = ((originX + width) / _tileSize).floor();
            final lastTileY = ((originY + height) / _tileSize).floor();

            final tiles = <Widget>[];
            for (var tx = firstTileX; tx <= lastTileX; tx++) {
              for (var ty = firstTileY; ty <= lastTileY; ty++) {
                if (ty < 0 || ty >= n) continue;
                var wrappedX = tx % n;
                if (wrappedX < 0) wrappedX += n;

                final left = tx * _tileSize - originX;
                final top = ty * _tileSize - originY;

                tiles.add(
                  Positioned(
                    left: left,
                    top: top,
                    width: _tileSize,
                    height: _tileSize,
                    child: Image.network(
                      'https://tile.openstreetmap.org/$z/$wrappedX/$ty.png',
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) =>
                          Container(color: const Color(0xFFE8EEF3)),
                    ),
                  ),
                );
              }
            }

            return Stack(
              children: [
                // Map tiles + tap handling.
                Positioned.fill(
                  child: GestureDetector(
                    onTapUp: (details) {
                      final worldX = details.localPosition.dx + originX;
                      final worldY = details.localPosition.dy + originY;
                      final lng = _tileXToLng(worldX / _tileSize, z);
                      final lat = _tileYToLat(worldY / _tileSize, z);
                      widget.onLocationChanged(lat, lng);
                    },
                    child: Stack(children: tiles),
                  ),
                ),

                // Center pin (marks the current location).
                Positioned(
                  left: width / 2 - 23,
                  top: height / 2 - 46,
                  child: IgnorePointer(
                    child: Icon(
                      Icons.location_on,
                      color: t.royal,
                      size: 46,
                      shadows: const [
                        Shadow(
                          color: Colors.black38,
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),

                // Zoom controls.
                Positioned(
                  right: 12,
                  top: 12,
                  child: Column(
                    children: [
                      _ZoomButton(
                        icon: Icons.add,
                        onTap: () => setState(
                          () => _zoom = (_zoom + 1).clamp(3, 18),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _ZoomButton(
                        icon: Icons.remove,
                        onTap: () => setState(
                          () => _zoom = (_zoom - 1).clamp(3, 18),
                        ),
                      ),
                    ],
                  ),
                ),

                // Coordinate badge.
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.place_rounded, size: 14, color: t.royal),
                        const SizedBox(width: 6),
                        Text(
                          '${widget.latitude.toStringAsFixed(4)}, ${widget.longitude.toStringAsFixed(4)}',
                          style: TextStyle(
                            color: t.text,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // OSM attribution (required by the OSM tile usage policy).
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    color: Colors.white.withValues(alpha: 0.7),
                    child: const Text(
                      '© OpenStreetMap',
                      style: TextStyle(fontSize: 9, color: Colors.black54),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 18, color: Colors.grey.shade800),
        ),
      ),
    );
  }
}