/// The one payment-proof attachment control, shared by the counter's Receive
/// Payment page and the student portal's Pay Online dialog.
///
/// It exists so there is exactly one implementation of "pick a screenshot,
/// check it, preview it, upload it to the private `payment-proofs` bucket".
/// Before this, the counter page had a button that assigned a hardcoded asset
/// path as the "proof" — which uploaded nothing, pointed the payment row at a
/// file that does not exist, and (because the RPC treats any non-null proof as
/// an unverified submission) quietly left a cash payment sitting as *pending*
/// instead of settling the challan.
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_tokens.dart';

/// The private bucket payment screenshots live in.
///
/// Its storage policy keys on `auth.uid()` matching the FIRST folder of the
/// object path, so every path must begin with the signed-in user's **auth id**
/// — not their `students.id`, which is a different uuid and gets a flat 403
/// "new row violates row-level security policy". The two are easy to confuse
/// and the error does not say which one it wanted.
const String paymentProofBucket = 'payment-proofs';

/// What the school accepts as a payment screenshot.
const Set<String> paymentProofExtensions = {'jpg', 'jpeg', 'png'};

String _extensionOf(String name) {
  final dot = name.lastIndexOf('.');
  return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
}

/// The picker reports no MIME type on some platforms; fall back to the
/// extension so Storage does not label a screenshot as octet-stream.
String _contentTypeFor(XFile file) {
  final reported = file.mimeType;
  if (reported != null && reported.isNotEmpty) return reported;
  return _extensionOf(file.name) == 'png' ? 'image/png' : 'image/jpeg';
}

/// Where one proof is stored inside [paymentProofBucket].
///
/// Pure, and separate from the upload, because the FIRST segment is the whole
/// security boundary: the bucket policy admits the write only when it equals
/// `auth.uid()`. Passing anything else — most temptingly the payer's
/// `students.id`, which is right there in the same code — is a bare 403 that
/// names neither id and reads like a broken bucket.
///
/// [timestamp] is injectable so the result is assertable without a clock.
String paymentProofPath({
  required String userId,
  required String challanId,
  required String fileName,
  int? timestamp,
}) {
  final stamp = timestamp ?? DateTime.now().millisecondsSinceEpoch;
  // A picked file can report an empty name on some platforms; the stamp alone
  // is still a valid, unique key, and Storage rejects a path ending in "/".
  final safeName = fileName.trim().isEmpty ? 'proof' : fileName.trim();
  return '$userId/$challanId/${stamp}_$safeName';
}

/// A screenshot the user has chosen but not yet uploaded.
class PaymentProof {
  const PaymentProof(this.file, this.bytes);

  final XFile file;

  /// Read once at pick time, so the preview does not re-read the file on every
  /// keystroke and the upload sends exactly what was previewed.
  final Uint8List bytes;

  String get name => file.name;
}

/// Uploads [proof] and returns the storage path to record against the payment.
///
/// Call this **before** creating the payment: if it throws, no payment row is
/// created, so a challan can never carry a receipt whose proof is missing.
Future<String> uploadPaymentProof({
  required SupabaseClient client,
  required String challanId,
  required PaymentProof proof,
}) async {
  final userId = client.auth.currentUser?.id;
  if (userId == null) {
    throw StateError('Your session has expired. Please sign in again.');
  }
  final path = paymentProofPath(
    userId: userId,
    challanId: challanId,
    fileName: proof.name,
  );
  await client.storage
      .from(paymentProofBucket)
      .uploadBinary(
        path,
        proof.bytes,
        fileOptions: FileOptions(contentType: _contentTypeFor(proof.file)),
      );
  return path;
}

/// A short-lived URL for a stored proof.
///
/// One implementation for the two screens that show proofs — the counter's
/// verification page and the student's own fee page — which had the same three
/// lines each. An already-absolute URL is passed straight through: legacy rows
/// stored one instead of a bucket path.
Future<String> paymentProofUrl(SupabaseClient client, String path) async {
  if (path.startsWith('http')) return path;
  return client.storage.from(paymentProofBucket).createSignedUrl(path, 300);
}

/// Pick / preview / replace / remove, in one bordered block.
class PaymentProofField extends StatefulWidget {
  const PaymentProofField({
    super.key,
    required this.proof,
    required this.onChanged,
    this.enabled = true,
    this.title = 'Payment Proof Screenshot',
    this.emptyHint = 'Attach the receipt or bank transfer screenshot.',
    this.attachedHint,
  });

  final PaymentProof? proof;
  final ValueChanged<PaymentProof?> onChanged;
  final bool enabled;
  final String title;
  final String emptyHint;

  /// Shown in place of [emptyHint] once a file is attached — the counter and
  /// the portal say different things about what happens next.
  final String? attachedHint;

  @override
  State<PaymentProofField> createState() => _PaymentProofFieldState();
}

class _PaymentProofFieldState extends State<PaymentProofField> {
  final _picker = ImagePicker();

  /// Native gallery selection. There is deliberately no path or URL field.
  Future<void> _pick() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2000,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;

    final extension = _extensionOf(file.name);
    // `pickImage` will happily return a HEIC or WebP; the school only accepts
    // the three formats its staff can open.
    if (extension.isNotEmpty && !paymentProofExtensions.contains(extension)) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Only JPG, JPEG or PNG screenshots can be attached.'),
        ),
      );
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    widget.onChanged(PaymentProof(file, bytes));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final proof = widget.proof;
    final enabled = widget.enabled;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.bg,
        borderRadius: BorderRadius.circular(t.radiusSm),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                proof != null
                    ? Icons.image_rounded
                    : Icons.add_photo_alternate_rounded,
                color: proof != null ? t.green : t.gray,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: t.text,
                      ),
                    ),
                    Text(
                      proof != null
                          ? (widget.attachedHint ?? proof.name)
                          : widget.emptyHint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: t.gray),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Replace sits beside Remove so a wrong screenshot can be swapped in
          // one tap, before anything is uploaded or saved.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: proof == null
                ? [
                    OutlinedButton.icon(
                      onPressed: enabled ? _pick : null,
                      icon: const Icon(Icons.photo_library_outlined, size: 16),
                      label: const Text('Attach Proof'),
                    ),
                  ]
                : [
                    OutlinedButton.icon(
                      onPressed: enabled ? _pick : null,
                      icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                      label: const Text('Replace'),
                    ),
                    OutlinedButton.icon(
                      onPressed: enabled ? () => widget.onChanged(null) : null,
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      label: const Text('Remove'),
                    ),
                  ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'JPG, JPEG or PNG.',
              style: TextStyle(fontSize: 11.5, color: t.gray),
            ),
          ),
          // Preview before saving: these are the exact bytes that get uploaded.
          if (proof != null) ...[
            const SizedBox(height: 12),
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(t.radiusSm),
                border: Border.all(color: t.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.memory(proof.bytes, fit: BoxFit.contain),
            ),
          ],
        ],
      ),
    );
  }
}
