<<<<<<< HEAD
# beat_royale_mobile

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
=======
# Beat Royale

MVP Flutter para Android de supervivencia rítmica. La posición de `just_audio`
alimenta el motor de partida; providers `Notifier` coordinan la selección de
pista, el loadout y el estado de la partida. El avatar se renderiza con un
modelo 3D `.glb` mediante `flutter_3d_controller`.

## Recursos necesarios

Añade estos recursos antes de probar una partida completa:

- `assets/audio/tracks/neon_pulse.mp3`
- `assets/audio/tracks/midnight_drift.mp3`
- `assets/models/avatar/base/avatar_base.glb`

El GLB debe incluir las animaciones `Idle` y `Dance`. Para que el cambio de
atuendo y accesorio se vea, el modelo debe exponer texturas con nombres que
coincidan con las opciones del camerino (`street_neon`, `cyber_runner`,
`night_dj`, `visor_pulse` y `headphones`). Si falta un recurso, la UI informa
el problema en lugar de simular audio o mostrar una imagen plana del avatar.

## Comprobaciones y APK

```shell
flutter analyze
flutter test test/widget_test.dart
flutter build apk --debug
```

El APK de depuración se genera en
`build/app/outputs/flutter-apk/app-debug.apk`.

## Compatibilidad Android de InAppWebView

`flutter_inappwebview_android` aún no publica una versión con soporte para
AGP que rechaza `proguard-android.txt`. El override local en
`third_party/flutter_inappwebview_android` conserva la versión 1.1.3 y cambia
ese archivo por `proguard-android-optimize.txt`. Al actualizar la dependencia,
revisa si la corrección ya está en una versión publicada y retira el override
y el fork local cuando corresponda.
>>>>>>> ac9605bb2c296b2694ea0e98e5c569b7d0b2611f
