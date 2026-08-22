// The storage key a payment proof is written under.
//
// This looks like string formatting and is actually the security boundary. The
// `payment-proofs` bucket admits a write only when the FIRST path segment
// equals `auth.uid()`; anything else is a bare 403 that names neither the id it
// got nor the one it wanted.
//
// The trap is specific and was hit for real while verifying this module: a
// student has two uuids in scope — their `profiles.id` (which IS their auth id)
// and their `students.id` — and the wrong one produces a 403 that reads exactly
// like a bucket with no policy at all. These pin the contract so the next
// person does not spend an afternoon on it.

import 'package:edumanage/features/finance/presentation/widgets/payment_proof_field.dart';
import 'package:flutter_test/flutter_test.dart';

const _authId = 'e2831aa6-e79d-4ea4-8081-82ed00839d17';
const _challanId = 'ad362b93-c8c5-49ff-b682-082233e67519';

void main() {
  group('paymentProofPath', () {
    test('files the proof under the auth id, first', () {
      final path = paymentProofPath(
        userId: _authId,
        challanId: _challanId,
        fileName: 'receipt.png',
        timestamp: 1787327393118,
      );

      expect(
        path.split('/').first,
        _authId,
        reason:
            'The bucket policy compares auth.uid() to exactly this segment. '
            'Anything else — notably the payer\'s students.id — is a 403.',
      );
      expect(path, '$_authId/$_challanId/1787327393118_receipt.png');
    });

    test('keeps the challan id, so proofs group per bill', () {
      final path = paymentProofPath(
        userId: _authId,
        challanId: _challanId,
        fileName: 'a.jpg',
        timestamp: 1,
      );
      expect(path.split('/')[1], _challanId);
    });

    test('two proofs for one challan do not collide', () {
      String at(int t) => paymentProofPath(
        userId: _authId,
        challanId: _challanId,
        fileName: 'receipt.png',
        timestamp: t,
      );
      expect(at(1), isNot(at(2)));
    });

    test('an empty file name still yields a valid key', () {
      // `XFile.fromData` reports no name on some platforms, and a path ending
      // in "/" is rejected by Storage with a 400 InvalidKey.
      final path = paymentProofPath(
        userId: _authId,
        challanId: _challanId,
        fileName: '',
        timestamp: 7,
      );
      expect(path, endsWith('7_proof'));
      expect(path, isNot(endsWith('/')));
      expect(path.split('/').length, 3);
    });

    test('the bucket is the private one, not a shared document store', () {
      // Payment screenshots can show a bank account. If this ever becomes a
      // bucket the whole school can read, that is a privacy regression and
      // this test is the place it gets caught.
      expect(paymentProofBucket, 'payment-proofs');
    });
  });
}
