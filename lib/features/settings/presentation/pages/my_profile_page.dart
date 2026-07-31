import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_tokens.dart';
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

/// Profile State Notifier — now scoped PER LOGGED-IN USER.
///
/// Every instance of this notifier belongs to exactly one [userId]. Riverpod
/// creates a fresh instance whenever the userId changes (see the `.family`
/// provider below), so Admin/Teacher/Student accounts never bleed into each
/// other's avatar, name, or address — each has its own SharedPreferences keys
/// suffixed with `_<userId>`.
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
           latitude: 51.505,
           longitude: -0.09,
         ),
       ) {
    _loadFromPrefs();
  }

  // Per-user scoped keys — this is the actual fix for Bug 1.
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
      final name = prefs.getString(_nameKey) ?? state.fullName;
      final phone = prefs.getString(_phoneKey) ?? state.phoneNumber;
      final addr = prefs.getString(_addressKey) ?? state.address;
      final lat = prefs.getDouble(_latKey) ?? state.latitude;
      final lng = prefs.getDouble(_lngKey) ?? state.longitude;

      final avatarBase64 = prefs.getString(_avatarKey);
      final bannerBase64 = prefs.getString(_bannerKey);

      final avatarB = avatarBase64 != null ? base64Decode(avatarBase64) : null;
      final bannerB = bannerBase64 != null ? base64Decode(bannerBase64) : null;

      state = MyProfileData(
        fullName: name,
        email: state.email,
        phoneNumber: phone,
        address: addr,
        latitude: lat,
        longitude: lng,
        avatarBytes: avatarB,
        bannerBytes: bannerB,
      );
    } catch (e) {
      if (kDebugMode) print('Error loading profile for $userId: $e');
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

  /// Drops the uploaded picture so the page falls back to the default artwork.
  /// The stored key is removed rather than blanked, so a later load doesn't
  /// try to base64-decode an empty string.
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

/// FAMILY provider keyed by userId — this is what makes each account's
/// profile independent. `app_shell.dart` and this page must both call it as
/// `myProfileProvider(userId)`, not `myProfileProvider` (no more bare call).
final myProfileProvider =
    StateNotifierProvider.family<MyProfileNotifier, MyProfileData, String>((
      ref,
      userId,
    ) {
      final user = ref.watch(authControllerProvider).valueOrNull;
      return MyProfileNotifier(
        userId,
        // Seeds the REAL logged-in user's name/email immediately — this is the
        // fix for Bug 2 (no more flash of hardcoded "Admin User").
        initialName: user?.fullName ?? 'User',
        initialEmail: user?.email ?? '',
      );
    });

/// Artwork shown until the user uploads their own banner. Referenced by both
/// the banner itself and the "View" preview, so the two can't drift apart.
const String _defaultBannerUrl =
    'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?q=80&w=1200';

/// The three things you can do to a profile picture or banner.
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

  double _lat = 51.505;
  double _lng = -0.09;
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

  /// View / Change / Remove, shared by the avatar's camera button and the
  /// banner. Remove is disabled while the default artwork is showing — there is
  /// nothing of the user's to take away, and a live-but-inert item reads as a
  /// bug.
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

  /// Full-bleed preview of whichever picture was tapped. [InteractiveViewer]
  /// so a banner that is wider than the dialog can still be inspected.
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
      // Opens the native file explorer on desktop and a browser picker on web.
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      final bytes = result?.files.singleOrNull?.bytes;
      if (bytes != null) {
        // The auth state can complete after this page is first created. Always
        // resolve the signed-in id at the moment of saving so this page and
        // the shell sidebar write/read the exact same profile record.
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
    // Do not keep reading the temporary `guest` family instance if the auth
    // session arrives just after initState. The sidebar keys profiles by this
    // same id, so this keeps both avatars in lockstep.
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
              // 1. Banner Card
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Sized to the banner PLUS the 40px the avatar overhangs
                    // by. The Stack used to be only as tall as the banner, so
                    // the avatar's bottom 40px — which is where the camera
                    // button sits — rendered outside the Stack's box. With
                    // `Clip.none` that still paints, but Flutter does not hit
                    // test outside a parent's bounds, so the camera button was
                    // completely untappable. The trailing gap below shrank by
                    // the same 40px, so nothing moves visually.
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
                            // 0, not -40: the Stack is now 220 tall (banner
                            // 180 + the 40px overhang) so the avatar sits in
                            // exactly the same place while staying inside its
                            // parent's box, which is what makes the camera
                            // button hit-testable.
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
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.email ?? profile.email,
                            style: TextStyle(
                              color: t.gray,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Click the camera icon to change your profile picture. Hover the banner to change it.',
                            style: TextStyle(
                              color: t.grayLt,
                              fontSize: 12.5,
                              fontStyle: FontStyle.italic,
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
                    Text(
                      'Personal Information',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Full name *',
                        hintText: 'Enter your full name',
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? 'Full name is required'
                          : null,
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      initialValue: user?.email ?? profile.email,
                      enabled: false,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        helperText: 'Email cannot be changed here.',
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _phoneCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Phone number',
                        hintText: 'e.g. +1 555 000 0000',
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _addressCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Address',
                        hintText: 'Enter your address',
                      ),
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
                        Text(
                          'Map Location',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: t.text,
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _lat = 51.5074;
                              _lng = -0.1278;
                              _addressCtrl.text =
                                  'Trafalgar Square, London, WC2N 5DN';
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text(
                                  'Location detected: Trafalgar Square, London',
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
                    const SizedBox(height: 16),
                    MapSimulator(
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

/// Simulated Map Widget.
class MapSimulator extends StatefulWidget {
  final double latitude;
  final double longitude;
  final Function(double lat, double lng) onLocationChanged;

  const MapSimulator({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.onLocationChanged,
  });

  @override
  State<MapSimulator> createState() => _MapSimulatorState();
}

class _MapSimulatorState extends State<MapSimulator> {
  double _zoom = 1.0;
  Offset _panOffset = Offset.zero;
  late Offset _markerOffset;

  @override
  void initState() {
    super.initState();
    _markerOffset = const Offset(260, 120);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final mapWidth = constraints.maxWidth;
        const mapHeight = 240.0;

        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: mapWidth,
            height: mapHeight,
            decoration: BoxDecoration(
              border: Border.all(color: t.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              children: [
                GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      _panOffset += details.delta;
                    });
                  },
                  onTapUp: (details) {
                    setState(() {
                      _markerOffset = details.localPosition;
                      final lat =
                          51.505 -
                          (_markerOffset.dy - 120 - _panOffset.dy) *
                              0.00015 /
                              _zoom;
                      final lng =
                          -0.09 +
                          (_markerOffset.dx - mapWidth / 2 - _panOffset.dx) *
                              0.00030 /
                              _zoom;
                      widget.onLocationChanged(lat, lng);
                    });
                  },
                  child: CustomPaint(
                    size: Size(mapWidth, mapHeight),
                    painter: _SimulatedMapPainter(
                      zoom: _zoom,
                      panOffset: _panOffset,
                      markerOffset: _markerOffset,
                      pinColor: t.royal,
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Column(
                    children: [
                      _zoomButton(
                        icon: Icons.add,
                        onPressed: () => setState(
                          () => _zoom = (_zoom + 0.2).clamp(0.6, 2.0),
                        ),
                      ),
                      const SizedBox(height: 4),
                      _zoomButton(
                        icon: Icons.remove,
                        onPressed: () => setState(
                          () => _zoom = (_zoom - 0.2).clamp(0.6, 2.0),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      '${widget.latitude.toStringAsFixed(4)}, ${widget.longitude.toStringAsFixed(4)}',
                      style: TextStyle(
                        color: t.text,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _zoomButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon, size: 18, color: Colors.grey.shade800),
        ),
      ),
    );
  }
}

class _SimulatedMapPainter extends CustomPainter {
  final double zoom;
  final Offset panOffset;
  final Offset markerOffset;
  final Color pinColor;

  _SimulatedMapPainter({
    required this.zoom,
    required this.panOffset,
    required this.markerOffset,
    required this.pinColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFF4F3F0);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(zoom);
    canvas.translate(
      -size.width / 2 + panOffset.dx / zoom,
      -size.height / 2 + panOffset.dy / zoom,
    );

    final gridPaint = Paint()
      ..color = const Color(0xFFE5E3DF)
      ..strokeWidth = 1.0;
    const gridSpacing = 40.0;
    for (double x = -400; x < size.width + 400; x += gridSpacing) {
      canvas.drawLine(Offset(x, -200), Offset(x, size.height + 200), gridPaint);
    }
    for (double y = -200; y < size.height + 200; y += gridSpacing) {
      canvas.drawLine(Offset(-400, y), Offset(size.width + 400, y), gridPaint);
    }

    final riverPaint = Paint()
      ..color = const Color(0xFFC4D9ED)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 32.0
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(-400, size.height * 0.7);
    path.cubicTo(
      size.width * 0.1,
      size.height * 0.8,
      size.width * 0.3,
      size.height * 0.4,
      size.width * 0.6,
      size.height * 0.5,
    );
    path.cubicTo(
      size.width * 0.8,
      size.height * 0.6,
      size.width * 0.9,
      size.height * 0.3,
      size.width + 400,
      size.height * 0.4,
    );
    canvas.drawPath(path, riverPaint);

    final parkPaint = Paint()..color = const Color(0xFFD4ECC5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.1, size.height * 0.2, 80, 50),
        const Radius.circular(8),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.35, size.height * 0.65, 100, 40),
        const Radius.circular(8),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.7, size.height * 0.6, 90, 60),
        const Radius.circular(8),
      ),
      parkPaint,
    );

    final roadOutlinePaint = Paint()
      ..color = const Color(0xFFDCDAD5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round;

    final roadPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round;

    void drawRoad(Offset start, Offset end) {
      canvas.drawLine(start, end, roadOutlinePaint);
      canvas.drawLine(start, end, roadPaint);
    }

    drawRoad(const Offset(-400, 50), const Offset(1000, 50));
    drawRoad(const Offset(-400, 160), const Offset(1000, 160));
    drawRoad(const Offset(100, -200), const Offset(100, 400));
    drawRoad(const Offset(350, -200), const Offset(350, 400));
    drawRoad(const Offset(600, -200), const Offset(600, 400));

    drawRoad(const Offset(-200, -200), const Offset(200, 300));
    drawRoad(const Offset(400, -200), const Offset(800, 300));

    _drawLabel(
      canvas,
      "Covent Garden",
      Offset(size.width * 0.15, size.height * 0.25),
    );
    _drawLabel(
      canvas,
      "Waterloo",
      Offset(size.width * 0.40, size.height * 0.70),
    );
    _drawLabel(
      canvas,
      "Southwark",
      Offset(size.width * 0.75, size.height * 0.65),
    );
    _drawLabel(
      canvas,
      "River Thames",
      Offset(size.width * 0.5, size.height * 0.46),
      italic: true,
      size: 9,
    );
    _drawLabel(
      canvas,
      "LONDON",
      Offset(size.width * 0.5, 30),
      bold: true,
      size: 14,
    );

    canvas.restore();

    final pinPaint = Paint()..color = pinColor;
    final shadowPaint = Paint()..color = Colors.black26;

    final visualMarkerX =
        (markerOffset.dx - size.width / 2) * zoom +
        size.width / 2 +
        panOffset.dx;
    final visualMarkerY =
        (markerOffset.dy - size.height / 2) * zoom +
        size.height / 2 +
        panOffset.dy;

    canvas.drawCircle(Offset(visualMarkerX, visualMarkerY), 4, shadowPaint);

    final pinPath = Path();
    pinPath.moveTo(visualMarkerX, visualMarkerY);
    pinPath.cubicTo(
      visualMarkerX - 12,
      visualMarkerY - 20,
      visualMarkerX - 12,
      visualMarkerY - 32,
      visualMarkerX,
      visualMarkerY - 32,
    );
    pinPath.cubicTo(
      visualMarkerX + 12,
      visualMarkerY - 32,
      visualMarkerX + 12,
      visualMarkerY - 20,
      visualMarkerX,
      visualMarkerY,
    );
    canvas.drawPath(pinPath, pinPaint);

    final whitePaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(visualMarkerX, visualMarkerY - 22), 4, whitePaint);
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset position, {
    bool bold = false,
    bool italic = false,
    double size = 10,
  }) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: const Color(0xFF5C5A56),
          fontSize: size,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          shadows: const [
            Shadow(color: Colors.white, offset: Offset(1, 1), blurRadius: 1),
            Shadow(color: Colors.white, offset: Offset(-1, 1), blurRadius: 1),
            Shadow(color: Colors.white, offset: Offset(1, -1), blurRadius: 1),
            Shadow(color: Colors.white, offset: Offset(-1, -1), blurRadius: 1),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        position.dx - textPainter.width / 2,
        position.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _SimulatedMapPainter oldDelegate) {
    return oldDelegate.zoom != zoom ||
        oldDelegate.panOffset != panOffset ||
        oldDelegate.markerOffset != markerOffset ||
        oldDelegate.pinColor != pinColor;
  }
}
