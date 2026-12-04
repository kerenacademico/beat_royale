# Beat Royale 3D Web

Vite + Three.js browser prototype, isolated from the Flutter app. The original game images, audio and avatar model are copied into `public/assets/`.

## Run locally

```powershell
cd C:\Users\telefonica\Desktop\beat_royale\beat_royale_3d_web
npm install
npm run dev
```

Open the URL Vite prints (normally `http://localhost:5173/`).

## Run on an Android phone over USB

The separate `mobile_app/` Flutter host serves packaged game assets from a loopback-only HTTP server inside the app, avoiding Android WebView restrictions on loading a GLB from `file://`. Its avatar copy is resized for mobile; the original model remains unchanged for desktop. The phone does not need Wi-Fi or a running Vite server. Enable USB debugging, connect the phone, then run:

```powershell
cd C:\Users\telefonica\Desktop\beat_royale\beat_royale_3d_web
npm run build:mobile
cd mobile_app
flutter pub get
flutter devices
flutter run -d 7d4pca9tz9gyifee
```

If Flutter lists a different device ID, substitute that ID in the final command. When changing the web game later, rerun `npm run build:mobile` before `flutter run`.

## Controls

- **PC:** WASD to move, Shift to sprint, Space to dive/jump, Ctrl to crouch, 1/2 to switch instruments, E to pick up, Q to drop the equipped instrument, left-click to fire, right-drag or mouse movement after pointer lock to rotate the camera, Esc to pause.
- **Touch:** left joystick to move, Sprint / Jump / Crouch / Pick up / Drop / weapon slots / Fire buttons, drag the right side to rotate the camera.

The local match uses the same Bermuda-style map image for the 3D terrain and minimap, randomized bot and loot spawns, solid cover collisions, and pooled 3D musical-note projectiles. Survival bots compete with one another, and the player receives brief projectile protection after landing. Instruments show their base damage and body-zone multipliers in the shop. The local bots do not connect to online matchmaking. If the GLB or map texture cannot load, the app keeps running with a procedural character or terrain. The current avatar file has no animation clips, so the character uses procedural movement and shooting fallbacks.
