/// Downscales user-picked images before they are stored.
///
/// The profile picker hands back the raw file bytes with no size limit, and the
/// profile notifier base64-encodes those into SharedPreferences (+33% on top of
/// the file size). A single 5 MB phone photo therefore became ~6.7 MB of string
/// — twice over, once for the avatar and once for the banner, for every user.
/// On Android the whole preferences file is read into memory at startup, so
/// that lands directly on the app's launch path.
///
/// Capping the longest edge fixes it at the source: an avatar rendered at 96 px
/// gains nothing from a 4000 px original.
library;

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Longest-edge caps. Generous enough to stay crisp on a 3x display, small
/// enough that the encoded string stays in the tens of kilobytes.
const int kAvatarMaxEdge = 512;
const int kBannerMaxEdge = 1600;

/// Bytes above which an image is re-encoded even if it is already within the
/// dimension cap (a small but pathologically-encoded file).
const int kImageMaxBytes = 600 * 1024;

/// Returns [bytes] scaled so its longest edge is at most [maxEdge].
///
/// Returns the ORIGINAL bytes when they are already small enough, and also when
/// re-encoding would make them bigger — PNG (the only encoder `dart:ui`
/// exposes) is lossless, so a photographic JPEG can inflate when converted.
/// Never throws: an undecodable file falls back to the input, so the caller's
/// behaviour is unchanged for anything this cannot improve.
Future<Uint8List> downscaleImage(
  Uint8List bytes, {
  required int maxEdge,
  int maxBytes = kImageMaxBytes,
}) async {
  try {
    final descriptor = await ui.ImageDescriptor.encoded(
      await ui.ImmutableBuffer.fromUint8List(bytes),
    );
    final width = descriptor.width;
    final height = descriptor.height;
    final longest = width > height ? width : height;

    // Already modest in both dimensions and file size — leave it untouched.
    if (longest <= maxEdge && bytes.lengthInBytes <= maxBytes) {
      descriptor.dispose();
      return bytes;
    }

    final scale = maxEdge / longest;
    final targetWidth = longest <= maxEdge ? width : (width * scale).round();
    final targetHeight = longest <= maxEdge ? height : (height * scale).round();

    final codec = await descriptor.instantiateCodec(
      targetWidth: targetWidth.clamp(1, width),
      targetHeight: targetHeight.clamp(1, height),
    );
    final frame = await codec.getNextFrame();
    final encoded = await frame.image.toByteData(
      format: ui.ImageByteFormat.png,
    );

    frame.image.dispose();
    codec.dispose();
    descriptor.dispose();

    if (encoded == null) return bytes;
    final out = encoded.buffer.asUint8List();
    // Keep whichever is actually smaller — see the PNG caveat above.
    return out.lengthInBytes < bytes.lengthInBytes ? out : bytes;
  } catch (e) {
    if (kDebugMode) debugPrint('Image downscale skipped: $e');
    return bytes;
  }
}
