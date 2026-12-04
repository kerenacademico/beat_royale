# Diseño: Beat Fire Royale — shooter musical local

## Capas
- `lib/domain/entities/`: definiciones inmutables de arma, combatiente, inventario, zona y estado de partida; no dependen de Flutter.
- `lib/application/game_engine/`: movimiento, apuntado, impactos, IA local, economía/rondas y zona segura como reglas Dart puras.
- `lib/application/ports/`: contratos de identidad y de salas/comandos de combate.
- `lib/application/providers/`: Riverpod mantiene modo, perfil local, partida y estado derivado.
- `lib/infrastructure/`: gateway de bots y perfil invitado; adaptadores futuros Google/Firebase/Supabase viven detrás de los puertos.
- `lib/presentation/`: lobby con selector de modo, tienda, mapa táctico 2.5D, avatar `.glb`, joystick y HUD para pulgares.
- El avatar se renderiza con `Flutter3DController`; solo se solicita un clip si el GLB lo declara. El GLB actual no tiene animaciones, por lo que la UI comunica ese límite y no inventa clips.

## Reglas de combate
- Guitarra: cadencia alta, daño medio y alcance medio.
- Bajo: cadencia lenta, impacto alto, alcance corto y daño radial.
- Sintetizador: alcance y precisión altos con cadencia baja.
- Percusión: pulso radial que aplica daño y ralentización temporal.
- Multiplicadores de zona: cabeza `2.0`, torso `1.0`, extremidades `0.75`; toda selección se resuelve en el motor desde coordenadas de apuntado, no desde widgets.
- `move`, `jump`, `crouch`, `fire`, `collect`, `equip`, `drop` y `tick` son comandos; el motor limita movimiento, cadencia, alcance, daño y fases.
- Los bots actúan dentro de `tick` con estado reproducible. La UI solo aporta el delta de tiempo y la entrada del joystick.

## Modos
- Duelo: 8 combatientes (jugador + 3 aliados vs. 4 enemigos), compra por ronda, reinicio de salud/spawns, marcador y cierre al ganar 3 rondas.
- Sobrevivir: entrada aérea y salto al mapa, loot con inventario/equipamiento y una zona circular que reduce radio por fases. Fuera de la zona se aplica daño periódico y se emite un evento de alerta grave.
- La música puede seguir usando `just_audio`, pero no controla disparo ni movimiento.

## Puertos
- `PlayerIdentityRepository`: perfil invitado implementado localmente; `signInWithGoogle` queda como capacidad de adaptador que requiere configuración OAuth fuera del repositorio.
- `MatchRoomGateway`: creación/unión, snapshots, comandos y salida de sala. `LocalBotRoomGateway` permite juego sin conexión; no se conecta a otros dispositivos.
- Identificadores de sala y eventos no contienen dependencias de SDK de proveedor.

## Límites de presentación/runtime
- Esta entrega usa mapa táctico 2.5D de Flutter, no cámara en tercera persona ni física 3D. El modelo continúa siendo un GLB real visible, no una imagen plana.
- Orientación sigue bloqueada en horizontal. Joystick y acciones se ubican en zonas inferiores opuestas.
- Errores de audio/modelo/sala se presentan explícitamente; ninguna capa simula OAuth o conexión PVP exitosa.
- El visor del GLB muestra progreso mientras se monta y un error legible si no termina de cargar; Android permite el tráfico HTTP local que usa el WebView del renderer.
- Solo el jugador monta un WebView 3D. Rivales y aliados se representan como indicadores tácticos con equipo, nombre y salud para mantenerlos visibles sin instanciar un WebView por bot.
- El HUD expone dos ranuras numeradas de instrumento, controles circulares diferenciados y feedback textual para impactos críticos; la tienda de Duelo refleja su condición real de primero a tres rondas.
- La escena 2.5D sigue al jugador con proyección de profundidad, terreno desplazable y geometría de casas, muros, árboles y cajas; las colisiones bloquean el movimiento y la línea de tiro. El mismo mapa se usa en el minimapa circular.
