import 'package:edumanage/core/persistence/hive_boxes.dart';
import 'package:edumanage/core/persistence/json_box_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

class _Row {
  const _Row(this.id);
  final String id;
}

void main() {
  useHiveTestBoxes();

  test('readAll preserves insertion order, not key order', () async {
    final store = JsonBoxStore<_Row>(
      HiveBoxes.meta,
      encode: (r) => {'id': r.id},
      decode: (j) => _Row(j['id'] as String),
      idOf: (r) => r.id,
    );
    // Deliberately inserted in an order that does NOT match how the keys sort.
    await store.putAll(const [_Row('zeta'), _Row('mid'), _Row('alpha')]);

    expect(
      store.readAll().map((r) => r.id).toList(),
      ['zeta', 'mid', 'alpha'],
    );
  });
}
