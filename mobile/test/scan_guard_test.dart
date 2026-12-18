import 'package:flutter_test/flutter_test.dart';
import 'package:vendo/features/scanner/domain/scan_guard.dart';

void main() {
  test('el mismo código se puede aceptar de nuevo después de 2 segundos', () {
    var now = DateTime.utc(2026, 12, 3, 12);
    final guard = ScanCooldownGuard(
      cooldown: const Duration(seconds: 2),
      requireIntentionalResetForSameCode: false,
      clock: () => now,
    );

    expect(guard.tryAccept(' 00750105530001 '), '00750105530001');
    now = now.add(const Duration(milliseconds: 1999));
    expect(guard.tryAccept('00750105530001'), isNull);
    now = now.add(const Duration(milliseconds: 1));
    expect(guard.tryAccept('00750105530001'), '00750105530001');
  });

  test('el cooldown se mantiene por código aunque se escaneen otros productos',
      () {
    var now = DateTime.utc(2026, 12, 3, 12);
    final guard = ScanCooldownGuard(
      cooldown: const Duration(seconds: 2),
      requireIntentionalResetForSameCode: false,
      clock: () => now,
    );

    expect(guard.tryAccept('A'), 'A');
    now = now.add(const Duration(milliseconds: 300));
    expect(guard.tryAccept('B'), 'B');
    now = now.add(const Duration(milliseconds: 300));
    expect(guard.tryAccept('A'), isNull);
  });

  test('el modo de acción intencional requiere reset explícito', () {
    var now = DateTime.utc(2026, 12, 3, 12);
    final guard = ScanCooldownGuard(
      cooldown: const Duration(seconds: 2),
      requireIntentionalResetForSameCode: true,
      clock: () => now,
    );

    expect(guard.tryAccept('MZ-100'), 'MZ-100');
    now = now.add(const Duration(seconds: 5));
    expect(guard.tryAccept('MZ-100'), isNull);

    guard.resetSameCodeLock('MZ-100');
    expect(guard.tryAccept('MZ-100'), 'MZ-100');
  });

  test('normalizeRawCode descarta vacíos y conserva ceros iniciales', () {
    expect(ScanCooldownGuard.normalizeRawCode('  '), isNull);
    expect(ScanCooldownGuard.normalizeRawCode(null), isNull);
    expect(ScanCooldownGuard.normalizeRawCode('000123'), '000123');
  });
}
