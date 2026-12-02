@'
---
name: flutter-3d-avatar
description: Reglas para renderizado 3D con volumen, iluminación PBR, animaciones esqueléticas y personalización modular de avatares estilo Free Fire en Flutter Android.
---
# Reglas de Avatar 3D en Flutter
- Prohibido usar recortes planos 2D para personajes: renderizar modelos 3D .glb con volumen, iluminación y sombras.
- Mantener base corporal unificada y cosméticos modulares sin recargar toda la pantalla.
- Liberar controladores 3D en dispose() y contener el peso de texturas y mallas para Android.
'@ | Set-Content -Path ".agents/skills/flutter-3d-avatar/SKILL.md" -Encoding UTF8