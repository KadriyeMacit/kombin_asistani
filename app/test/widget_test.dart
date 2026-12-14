import 'package:flutter_test/flutter_test.dart';
import 'package:kombin_asistani/hybrid/hybrid_router.dart';

void main() {
  test('HybridMode yerel SDK ile aynı dört modu taşır', () {
    expect(HybridMode.values, hasLength(4));
  });
}
