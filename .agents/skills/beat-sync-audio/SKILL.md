@'
---
name: beat-sync-audio
description: Reglas de sincronización rítmica con música usando posición de reproducción en milisegundos, BPM y gestión limpia del ciclo de vida de audio en Flutter.
---
# Reglas de Sincronización Musical y Audio
- Calcular beats y compases a partir de la posición real de reproducción en milisegundos y el BPM de la pista, no con timers sueltos.
- Separar la lógica de tiempos y ventanas de acierto del widget visual.
- Detener, pausar o restaurar correctamente el reproductor al salir de partida o cambiar de pantalla.
'@ | Set-Content -Path ".agents/skills/beat-sync-audio/SKILL.md" -Encoding UTF8