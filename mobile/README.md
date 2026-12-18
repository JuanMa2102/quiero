# Vendo Mobile (Flutter — Etapa 0)

Esqueleto base *offline-first* de **Vendo** con tema Material 3 (`#18181B`, `#FFFFFF`, `#A3E635`), GoRouter, Riverpod, pantallas iniciales de autenticación (crear empresa o unirse con liga de invitación), selector de tienda y navegación principal (**Ventas · Almacén · Historial · Más**).

## Siguientes pasos en máquina con Flutter SDK

1. Generar carpetas nativas de plataforma (Android):
   ```bash
   cd mobile
   flutter create . --platforms=android
   ```
   Asegura en `android/app/src/main/AndroidManifest.xml` el permiso de cámara:
   ```xml
   <uses-permission android:name="android.permission.CAMERA" />
   ```
   Y en `android/app/build.gradle` (o `build.gradle.kts`) que `minSdk` sea al menos `21` (recomendado `23`). `mobile_scanner` incluye el modelo **bundled** de ML Kit por defecto (no agregues `dev.steenbakker.mobile_scanner.useUnbundled=true` en `gradle.properties`), por lo que el escáner funciona desde la primera instalación en modo avión.
2. Descargar la fuente **Inter** en `assets/fonts/` y descomentar el bloque `fonts:` en `pubspec.yaml`.
3. Instalar dependencias, generar código Drift y verificar:
   ```bash
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   flutter analyze
   flutter test
   ```
4. Ejecutar apuntando al backend local:
   ```bash
   flutter run --dart-define=VENDO_API_URL=http://10.0.2.2:8000
   ```

