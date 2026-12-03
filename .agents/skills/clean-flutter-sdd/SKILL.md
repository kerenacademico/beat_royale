@'
---
name: clean-flutter-sdd
description: Reglas de arquitectura limpia en Flutter/Dart con Spec-Driven Development (OpenSpec) para separar dominio, lógica de juego, audio, 3D y UI.
---
# Reglas de Arquitectura Limpia y OpenSpec
- Mantener las reglas del juego y el motor rítmico en clases Dart puras, independientes de widgets y paquetes de UI.
- Definir primero la especificación en openspec/changes/ antes de escribir o modificar código de producción en lib/.
- Aislar adaptadores de audio, 3D y almacenamiento en sus capas correspondientes.
'@ | Set-Content -Path ".agents/skills/clean-flutter-sdd/SKILL.md" -Encoding UTF8