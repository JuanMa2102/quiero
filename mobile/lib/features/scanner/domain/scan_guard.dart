/// Lógica pura de control de repetición y normalización para lecturas de escáner.
class ScanCooldownGuard {
  ScanCooldownGuard({
    this.cooldown = const Duration(milliseconds: 1500),
    this.requireIntentionalResetForSameCode = false,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Duration cooldown;
  final bool requireIntentionalResetForSameCode;
  final DateTime Function() _clock;

  final Map<String, DateTime> _lastAcceptedAtByCode = {};
  final Set<String> _lockedCodes = {};

  /// Normaliza una lectura cruda conservando ceros iniciales.
  static String? normalizeRawCode(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Evalúa si un código detectado en un fotograma debe aceptarse o ignorarse.
  String? tryAccept(String? rawCode) {
    final code = normalizeRawCode(rawCode);
    if (code == null) return null;

    final now = _clock();
    _lastAcceptedAtByCode.removeWhere(
      (_, acceptedAt) => now.difference(acceptedAt) >= cooldown,
    );
    if (requireIntentionalResetForSameCode && _lockedCodes.contains(code)) {
      return null;
    }

    final lastAcceptedAt = _lastAcceptedAtByCode[code];
    if (lastAcceptedAt != null && now.difference(lastAcceptedAt) < cooldown) {
      return null;
    }

    _lastAcceptedAtByCode[code] = now;
    if (requireIntentionalResetForSameCode) _lockedCodes.add(code);
    return code;
  }

  /// Permite volver a escanear el mismo código tras una acción intencional del usuario.
  void resetSameCodeLock([String? rawCode]) {
    final code = normalizeRawCode(rawCode);
    if (code == null) {
      _lastAcceptedAtByCode.clear();
      _lockedCodes.clear();
      return;
    }
    _lastAcceptedAtByCode.remove(code);
    _lockedCodes.remove(code);
  }
}
