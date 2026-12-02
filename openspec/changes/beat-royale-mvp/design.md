# Diseño Técnico: Beat Royale

## Arquitectura por capas en `lib/`
- `lib/core/`: Tema visual oscuro/neón (`theme/`), constantes de ritmo y reloj/sincronización de audio (`audio_clock/`).
- `lib/domain/`: Entidades Dart puras (`Track`, `BeatNote`, `AvatarLoadout`, `MatchState`) e interfaces de repositorios sin depender de Flutter ni UI.
- `lib/application/`: Motor rítmico puro (`game_engine/`) y providers de Riverpod (`providers/`) que orquestan el estado de la partida y el camerino.
- `lib/infrastructure/`: Adaptadores concretos para `just_audio` (`audio/`) y persistencia local con `shared_preferences` (`storage/`).
- `lib/presentation/`: Pantallas (`home_player`, `avatar_wardrobe`, `battle_arena`, `results`) y widgets (`hud`, `avatar_3d` con `flutter_3d_controller`).

## Reglas clave
- El avance del beat se calcula desde la posición del reproductor en milisegundos y el BPM de la canción, nunca con `Timer.periodic` sueltos.
- Al salir de `BattleArena` o cambiar de pantalla, el reproductor de audio y los controladores 3D se limpian o restauran de forma segura.