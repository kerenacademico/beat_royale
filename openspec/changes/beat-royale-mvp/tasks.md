# Tareas de Implementación: Beat Royale MVP

- [ ] Crear tema oscuro neón en `lib/core/theme/` y navegación base con `go_router`.
- [ ] Definir entidades puras (`Track`, `BeatNote`, `AvatarLoadout`, `MatchResult`) en `lib/domain/entities/`.
- [ ] Implementar motor rítmico puro en `lib/application/game_engine/` (ventanas Perfect/Good/Miss, combo, daño/curación y escalado por ondas).
- [ ] Conectar `just_audio` en `lib/infrastructure/audio/` y persistencia de loadout/récords en `lib/infrastructure/storage/`.
- [ ] Construir `HomePlayerScreen`, `AvatarWardrobeScreen`, `BattleArenaScreen` y `ResultsScreen` conectadas con Riverpod.
- [ ] Integrar el modelo `.glb` con `flutter_3d_controller` en `lib/presentation/widgets/avatar_3d/` y probar compilación de APK en Android.