# Propuesta: Beat Fire Royale — shooter musical local

## Resumen
Evolucionar el prototipo de ritmo a un shooter táctico local de acción. Los instrumentos son armas, los disparos no requieren leer notas, y dos modos se juegan contra bots. La implementación actual es 2.5D dentro de Flutter: conserva el GLB como avatar 3D visible y declara puertos para identidad y salas remotas, sin afirmar que hay un runtime TPS, OAuth o PVP desplegado.

## Alcance
1. Catálogo de guitarra sónica, bajo pesado, sintetizador francotirador y percusión táctica con cadencia, alcance, daño y radio distintos.
2. Daño por impacto: cabeza 2.0x, torso 1.0x y extremidades 0.75x; bajo/percusiones aplican daño de área y la percusión ralentiza.
3. Movimiento táctil con joystick, carrera, salto, agacharse, retícula con asistencia y slots para equipar/soltar loot.
4. Duelo de Bandas 4v4 con bots, tienda antes de cada ronda, economía de ronda y victoria al alcanzar tres rondas.
5. Sobrevivir con entrada desde escenario aéreo, bots, loot, inventario, minimapa, zona segura por fases y daño/alerta de bajo fuera de zona.
6. Motor puro en Dart, perfil invitado local y puertos de aplicación para identidad y salas; el gateway local rellena la partida con bots.

## Assets y límites
- Avatar: `assets/models/avatar/base/avatar_base.glb`; se conserva el renderizador 3D. El modelo actual no expone clips de animación ni materiales de cosméticos, así que las acciones se representan sin sustituir el avatar por recortes 2D.
- Se reutilizan fondos, carátulas, badges y pistas ya registradas.
- La música es ambiente opcional; no gobierna la cadencia ni la precisión de los disparos.
- No forma parte de este cambio un runtime TPS 3D, autenticación Google configurada, transporte PVP ni backend real. Los puertos permiten añadirlos sin acoplar la UI o las reglas.
