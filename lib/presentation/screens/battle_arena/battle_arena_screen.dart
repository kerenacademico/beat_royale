import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/providers/combat_providers.dart';
import '../../../application/providers/game_providers.dart';
import '../../../domain/entities/combat_match.dart';
import '../../../domain/entities/track.dart';
import '../../../core/assets/game_assets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/avatar_loadout.dart';
import '../../../infrastructure/audio/track_audio_player.dart';
import '../../widgets/avatar_3d/avatar_3d_view.dart';
import '../../widgets/tactical_ui.dart';

class BattleArenaScreen extends ConsumerStatefulWidget {
  const BattleArenaScreen({super.key});

  @override
  ConsumerState<BattleArenaScreen> createState() => _BattleArenaScreenState();
}

class _BattleArenaScreenState extends ConsumerState<BattleArenaScreen>
    with WidgetsBindingObserver {
  static const _tickLengthMs = 50;
  Timer? _ticker;
  Timer? _fireFeedbackTimer;
  double _moveX = 0;
  double _moveY = 0;
  double _aimX = 80;
  double _aimY = 50;
  bool _running = false;
  bool _isFiring = false;
  bool _starting = true;
  bool _resultsOpened = false;
  bool _resumeMusicOnForeground = false;
  String? _startError;
  String? _zoneAudioError;
  String? _musicError;
  late TrackAudioPlayer _musicPlayer;
  late Track _selectedTrack;
  HitZone _targetZone = HitZone.torso;
  int _lastSoundEvent = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedTrack = ref.read(selectedTrackProvider);
    _musicPlayer = ref.read(trackAudioPlayerProvider);
    _startMatch();
    unawaited(_startAmbientTrack());
  }

  Future<void> _startAmbientTrack() async {
    try {
      await _musicPlayer.loadTrack(_selectedTrack);
      if (!mounted) return;
      unawaited(
        _musicPlayer.play().catchError((Object error, StackTrace stackTrace) {
          _showMusicError(error);
        }),
      );
    } catch (error) {
      _showMusicError(error);
    }
  }

  void _showMusicError(Object error) {
    if (mounted) {
      setState(() => _musicError = 'MÚSICA AMBIENTE NO DISPONIBLE: $error');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _resumeMusicOnForeground = _musicPlayer.isPlaying;
      if (_resumeMusicOnForeground) unawaited(_musicPlayer.pause());
    } else if (state == AppLifecycleState.resumed && _resumeMusicOnForeground) {
      _resumeMusicOnForeground = false;
      unawaited(
        _musicPlayer.play().catchError((Object error, StackTrace stackTrace) {
          _showMusicError(error);
        }),
      );
    }
  }

  Future<void> _startMatch() async {
    try {
      await ref.read(combatControllerProvider.notifier).startMatch();
      if (!mounted) return;
      _aimAtNearestOpponent();
      setState(() {
        _starting = false;
        _startError = null;
      });
      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(milliseconds: _tickLengthMs), (
        _,
      ) {
        ref
            .read(combatControllerProvider.notifier)
            .move(
              elapsedMs: _tickLengthMs,
              x: _moveX,
              y: _moveY,
              running: _running,
            );
        _checkZoneAlert();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _starting = false;
        _startError = 'No se pudo crear la sala local: $error';
      });
    }
  }

  void _checkZoneAlert() {
    final match = ref.read(combatControllerProvider);
    if (match.eventKind != CombatEventKind.zoneWarning ||
        match.eventSequence == _lastSoundEvent) {
      return;
    }
    _lastSoundEvent = match.eventSequence;
    unawaited(_playZoneWarning());
  }

  Future<void> _playZoneWarning() async {
    try {
      await ref.read(zoneBassPlayerProvider).playPulse();
    } catch (error) {
      if (mounted) {
        setState(() {
          _zoneAudioError = 'ALERTA DE BAJO NO DISPONIBLE: $error';
        });
      }
    }
  }

  void _moveJoystick(double x, double y) {
    setState(() {
      _moveX = x;
      _moveY = y;
    });
  }

  void _aimFromPointer(Offset localPosition, Size size) {
    setState(() {
      _aimX = (localPosition.dx / size.width * 100).clamp(0, 100).toDouble();
      _aimY = (localPosition.dy / size.height * 100).clamp(0, 100).toDouble();
    });
  }

  void _fire() {
    setState(() => _isFiring = true);
    _fireFeedbackTimer?.cancel();
    _fireFeedbackTimer = Timer(const Duration(milliseconds: 220), () {
      if (mounted) setState(() => _isFiring = false);
    });
    ref
        .read(combatControllerProvider.notifier)
        .fireAt(x: _aimX, y: _aimY, targetZone: _targetZone);
    _checkTerminal();
  }

  void _aimAtNearestOpponent() {
    final match = ref.read(combatControllerProvider);
    final opponents = match.opponents.toList()
      ..sort((a, b) {
        final distanceA = math.sqrt(
          math.pow(a.x - match.player.x, 2) + math.pow(a.y - match.player.y, 2),
        );
        final distanceB = math.sqrt(
          math.pow(b.x - match.player.x, 2) + math.pow(b.y - match.player.y, 2),
        );
        return distanceA.compareTo(distanceB);
      });
    if (opponents.isNotEmpty) {
      _aimX = opponents.first.x;
      _aimY = opponents.first.y;
    }
  }

  void _jump() {
    ref.read(combatControllerProvider.notifier).jump();
    _aimAtNearestOpponent();
  }

  void _checkTerminal() {
    final phase = ref.read(combatControllerProvider).phase;
    if (_resultsOpened ||
        (phase != BattlePhase.victory && phase != BattlePhase.eliminated)) {
      return;
    }
    _resultsOpened = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go('/results');
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _fireFeedbackTimer?.cancel();
    unawaited(_musicPlayer.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final match = ref.watch(combatControllerProvider);
    final loadout = ref.watch(avatarLoadoutProvider);
    final audioAlert = _zoneAudioError ?? _musicError;
    if (match.phase == BattlePhase.victory ||
        match.phase == BattlePhase.eliminated) {
      _checkTerminal();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: TacticalBackdrop(
          assetPath: GameAssets.arena,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (details) => _aimFromPointer(
                        details.localPosition,
                        constraints.biggest,
                      ),
                      onPanUpdate: (details) => _aimFromPointer(
                        details.localPosition,
                        constraints.biggest,
                      ),
                      child: CustomPaint(
                        painter: _BattlefieldPainter(
                          match: match,
                          aimX: _aimX,
                          aimY: _aimY,
                        ),
                      ),
                    ),
                  ),
                  _PlayerAvatarOnMap(
                    match: match,
                    loadout: loadout,
                    size: constraints.biggest,
                    action: match.player.isJumping
                        ? AvatarActionState.jumping
                        : match.player.isCrouching
                        ? AvatarActionState.crouching
                        : _isFiring
                        ? AvatarActionState.firing
                        : _moveX.abs() + _moveY.abs() > 0.1
                        ? AvatarActionState.running
                        : AvatarActionState.idle,
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    top: 8,
                    child: _CombatHud(
                      match: match,
                      onExit: () => context.go('/'),
                    ),
                  ),
                  if (audioAlert != null)
                    Positioned(
                      top: 62,
                      left: 16,
                      right: 16,
                      child: Text(
                        audioAlert,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.neonMagenta,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  Positioned(
                    left: 14,
                    bottom: 12,
                    child: _VirtualJoystick(onChanged: _moveJoystick),
                  ),
                  Positioned(
                    left: 25,
                    bottom: 142,
                    child: _HudAction(
                      label: _running ? 'SPRINT ON' : 'CORRER',
                      icon: Icons.directions_run,
                      accent: _running
                          ? AppColors.neonAmber
                          : AppColors.neonCyan,
                      compact: true,
                      onTap: () => setState(() => _running = !_running),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    bottom: 12,
                    child: _ActionCluster(
                      match: match,
                      targetZone: _targetZone,
                      onFire: _fire,
                      onJump: _jump,
                      onCrouch: () => ref
                          .read(combatControllerProvider.notifier)
                          .toggleCrouch(),
                      onChangeTargetZone: () {
                        setState(() {
                          _targetZone = switch (_targetZone) {
                            HitZone.head => HitZone.torso,
                            HitZone.torso => HitZone.limb,
                            HitZone.limb => HitZone.head,
                          };
                        });
                      },
                      onEquip: (weapon) => ref
                          .read(combatControllerProvider.notifier)
                          .equipWeapon(weapon),
                      onDrop: () => ref
                          .read(combatControllerProvider.notifier)
                          .dropEquippedWeapon(),
                      onCollect: (id) => ref
                          .read(combatControllerProvider.notifier)
                          .collectLoot(id),
                    ),
                  ),
                  if (_starting || _startError != null)
                    _StatusOverlay(
                      message: _starting
                          ? 'CONECTANDO CON BOTS LOCALES...'
                          : _startError!,
                      onRetry: _startError == null ? null : _startMatch,
                    ),
                  if (match.phase == BattlePhase.airborne)
                    _AirborneOverlay(
                      remainingSeconds: math.max(
                        0,
                        (8 - (match.elapsedMs ~/ 1000)),
                      ),
                      onJump: _jump,
                    ),
                  if (match.phase == BattlePhase.shop)
                    _MusicalShop(
                      match: match,
                      onBuy: (weapon) => ref
                          .read(combatControllerProvider.notifier)
                          .buyWeapon(weapon),
                      onBuyShield: () => ref
                          .read(combatControllerProvider.notifier)
                          .buyShield(),
                      onStart: () {
                        ref
                            .read(combatControllerProvider.notifier)
                            .startRound();
                        _aimAtNearestOpponent();
                      },
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CombatHud extends StatelessWidget {
  final CombatMatchSnapshot match;
  final VoidCallback onExit;

  const _CombatHud({required this.match, required this.onExit});

  @override
  Widget build(BuildContext context) {
    final player = match.player;
    final duel = match.mode == GameMode.bandDuel;
    return Row(
      children: [
        _HudAction(
          label: 'SALIR',
          icon: Icons.close,
          accent: AppColors.neonMagenta,
          compact: true,
          onTap: onExit,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TacticalPanel(
            accent: match.isOutsideZone
                ? AppColors.neonMagenta
                : AppColors.neonCyan,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    duel
                        ? 'DUELO  ${match.team0Rounds}  -  ${match.team1Rounds}  ·  RONDA ${match.roundNumber}'
                        : 'SOBREVIVIR  ·  ${match.opponents.length} RIVALES  ·  ZONA ${match.zonePhase}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _Meter(
                  label: 'HP',
                  value: player.health,
                  color: AppColors.neonMagenta,
                ),
                const SizedBox(width: 7),
                _Meter(
                  label: 'ESCUDO',
                  value: player.shield,
                  color: AppColors.neonCyan,
                ),
                const SizedBox(width: 8),
                Text(
                  'K.O. ${match.kills}',
                  style: const TextStyle(
                    color: AppColors.neonAmber,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        _Minimap(match: match),
      ],
    );
  }
}

class _Meter extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _Meter({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 82,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label ${value.round()}',
            style: TextStyle(
              color: color,
              fontSize: 8,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (value / 100).clamp(0.0, 1.0),
              minHeight: 5,
              color: color,
              backgroundColor: AppColors.surfaceElevated,
            ),
          ),
        ],
      ),
    );
  }
}

class _Minimap extends StatelessWidget {
  final CombatMatchSnapshot match;

  const _Minimap({required this.match});

  @override
  Widget build(BuildContext context) {
    return TacticalPanel(
      accent: match.isOutsideZone ? AppColors.neonMagenta : AppColors.neonCyan,
      padding: const EdgeInsets.all(3),
      child: SizedBox(
        width: 92,
        height: 48,
        child: CustomPaint(painter: _MinimapPainter(match)),
      ),
    );
  }
}

class _PlayerAvatarOnMap extends StatelessWidget {
  final CombatMatchSnapshot match;
  final AvatarLoadout loadout;
  final Size size;
  final AvatarActionState action;

  const _PlayerAvatarOnMap({
    required this.match,
    required this.loadout,
    required this.size,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    final player = match.player;
    const width = 112.0;
    const height = 152.0;
    final left = (player.x / 100 * size.width - width / 2)
        .clamp(0.0, math.max(0, size.width - width))
        .toDouble();
    final top = (player.y / 100 * size.height - height * 0.8)
        .clamp(0.0, math.max(0, size.height - height))
        .toDouble();
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: IgnorePointer(
        child: Opacity(
          opacity: player.isAlive ? 1 : 0.45,
          child: Avatar3DView(loadout: loadout, height: height, action: action),
        ),
      ),
    );
  }
}

class _VirtualJoystick extends StatefulWidget {
  final void Function(double x, double y) onChanged;

  const _VirtualJoystick({required this.onChanged});

  @override
  State<_VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<_VirtualJoystick> {
  Offset _knob = Offset.zero;
  static const double _diameter = 126;

  void _update(Offset point) {
    const center = Offset(_diameter / 2, _diameter / 2);
    final delta = point - center;
    final maxRadius = _diameter * 0.36;
    final distance = delta.distance;
    final limited = distance > maxRadius
        ? Offset.fromDirection(delta.direction, maxRadius)
        : delta;
    setState(() => _knob = limited);
    widget.onChanged(limited.dx / maxRadius, limited.dy / maxRadius);
  }

  void _release() {
    setState(() => _knob = Offset.zero);
    widget.onChanged(0, 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (details) => _update(details.localPosition),
      onPanUpdate: (details) => _update(details.localPosition),
      onPanEnd: (_) => _release(),
      onPanCancel: _release,
      child: CustomPaint(
        size: const Size.square(_diameter),
        painter: _JoystickPainter(_knob),
      ),
    );
  }
}

class _JoystickPainter extends CustomPainter {
  final Offset knob;

  const _JoystickPainter(this.knob);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center,
      size.width * 0.48,
      Paint()..color = AppColors.background.withValues(alpha: 0.78),
    );
    canvas.drawCircle(
      center,
      size.width * 0.46,
      Paint()
        ..color = AppColors.neonCyan.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var i = 0; i < 4; i++) {
      final angle = i * math.pi / 2;
      final point = center + Offset(math.cos(angle), math.sin(angle)) * 27;
      canvas.drawCircle(
        point,
        3,
        Paint()..color = AppColors.textSecondary.withValues(alpha: 0.7),
      );
    }
    canvas.drawCircle(
      center + knob,
      size.width * 0.2,
      Paint()..color = AppColors.neonCyan.withValues(alpha: 0.72),
    );
    canvas.drawCircle(
      center + knob,
      size.width * 0.2,
      Paint()
        ..color = AppColors.textPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _JoystickPainter oldDelegate) =>
      oldDelegate.knob != knob;
}

class _ActionCluster extends StatelessWidget {
  final CombatMatchSnapshot match;
  final HitZone targetZone;
  final VoidCallback onFire;
  final VoidCallback onJump;
  final VoidCallback onCrouch;
  final VoidCallback onChangeTargetZone;
  final ValueChanged<WeaponKind> onEquip;
  final VoidCallback onDrop;
  final ValueChanged<String> onCollect;

  const _ActionCluster({
    required this.match,
    required this.targetZone,
    required this.onFire,
    required this.onJump,
    required this.onCrouch,
    required this.onChangeTargetZone,
    required this.onEquip,
    required this.onDrop,
    required this.onCollect,
  });

  @override
  Widget build(BuildContext context) {
    final player = match.player;
    final nearbyLoot = match.loot.where(
      (item) =>
          math.sqrt(
            math.pow(item.x - player.x, 2) + math.pow(item.y - player.y, 2),
          ) <=
          10,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (nearbyLoot.isNotEmpty)
          _HudAction(
            label: 'RECOGER',
            icon: Icons.backpack,
            accent: AppColors.neonAmber,
            compact: true,
            onTap: () => onCollect(nearbyLoot.first.id),
          ),
        if (nearbyLoot.isNotEmpty) const SizedBox(height: 5),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final weapon in player.weapons)
              Padding(
                padding: const EdgeInsets.only(left: 5),
                child: _WeaponSlot(
                  weapon: weapon,
                  selected: weapon == player.equippedWeapon,
                  onTap: () => onEquip(weapon),
                ),
              ),
            const SizedBox(width: 5),
            _HudAction(
              label: 'SOLTAR',
              icon: Icons.remove_circle_outline,
              accent: AppColors.textSecondary,
              compact: true,
              onTap: onDrop,
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _HudAction(
              label: player.isCrouching ? 'LEVANTAR' : 'AGACHAR',
              icon: player.isCrouching
                  ? Icons.accessibility
                  : Icons.airline_seat_legroom_reduced,
              accent: AppColors.neonCyan,
              onTap: onCrouch,
            ),
            const SizedBox(width: 6),
            _HudAction(
              label: 'SALTAR',
              icon: Icons.north,
              accent: AppColors.neonAmber,
              onTap: onJump,
            ),
            const SizedBox(width: 6),
            Column(
              children: [
                _HudAction(
                  label: _zoneLabel(targetZone),
                  icon: Icons.center_focus_strong,
                  accent: targetZone == HitZone.head
                      ? AppColors.neonMagenta
                      : AppColors.neonCyan,
                  compact: true,
                  onTap: onChangeTargetZone,
                ),
                const SizedBox(height: 5),
                _HudAction(
                  label: 'DISPARAR',
                  icon: Icons.gps_fixed,
                  accent: AppColors.neonAmber,
                  large: true,
                  onTap: onFire,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  String _zoneLabel(HitZone zone) => switch (zone) {
    HitZone.head => 'CABEZA 2X',
    HitZone.torso => 'TORSO',
    HitZone.limb => 'EXTREM. 0.75X',
  };
}

class _WeaponSlot extends StatelessWidget {
  final WeaponKind weapon;
  final bool selected;
  final VoidCallback onTap;

  const _WeaponSlot({
    required this.weapon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.neonAmber : AppColors.neonCyan;
    return _HudAction(
      label: switch (weapon) {
        WeaponKind.electricGuitar => 'GUITAR',
        WeaponKind.heavyBass => 'BAJO',
        WeaponKind.synthSniper => 'SYNTH',
        WeaponKind.percussion => 'PERC.',
      },
      icon: switch (weapon) {
        WeaponKind.electricGuitar => Icons.music_note,
        WeaponKind.heavyBass => Icons.graphic_eq,
        WeaponKind.synthSniper => Icons.multitrack_audio,
        WeaponKind.percussion => Icons.album,
      },
      accent: color,
      compact: true,
      onTap: onTap,
    );
  }
}

class _HudAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;
  final bool compact;
  final bool large;

  const _HudAction({
    required this.label,
    required this.icon,
    required this.accent,
    required this.onTap,
    this.compact = false,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final width = large
        ? 92.0
        : compact
        ? 72.0
        : 78.0;
    final height = large
        ? 88.0
        : compact
        ? 38.0
        : 56.0;
    return Material(
      color: AppColors.background.withValues(alpha: 0.78),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            border: Border.all(
              color: accent.withValues(alpha: 0.85),
              width: 1.4,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: large
                    ? 30
                    : compact
                    ? 15
                    : 21,
                color: accent,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: large ? 9 : 7,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MusicalShop extends StatelessWidget {
  final CombatMatchSnapshot match;
  final ValueChanged<WeaponKind> onBuy;
  final VoidCallback onBuyShield;
  final VoidCallback onStart;

  const _MusicalShop({
    required this.match,
    required this.onBuy,
    required this.onBuyShield,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: AppColors.background.withValues(alpha: 0.72),
        child: Center(
          child: TacticalPanel(
            accent: AppColors.neonAmber,
            padding: const EdgeInsets.all(14),
            child: SizedBox(
              width: math.min(540, MediaQuery.sizeOf(context).width * 0.74),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'TIENDA MUSICAL  ·  ${match.team0Rounds} - ${match.team1Rounds}',
                    style: const TextStyle(
                      color: AppColors.neonAmber,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${match.credits} CRÉDITOS  ·  RONDA ${match.roundNumber} DE 5',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final spec in instrumentCatalog.values)
                        _ShopItem(
                          title: spec.name,
                          subtitle:
                              '${spec.damage.round()} DMG · ${spec.price} CR',
                          icon: _weaponIcon(spec.kind),
                          onTap: () => onBuy(spec.kind),
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  _ShopItem(
                    title: 'ESCUDO DE RITMO',
                    subtitle: '+45 ESCUDO · 250 CR',
                    icon: Icons.shield,
                    onTap: onBuyShield,
                  ),
                  const SizedBox(height: 10),
                  _HudAction(
                    label: 'INICIAR RONDA',
                    icon: Icons.play_arrow,
                    accent: AppColors.neonAmber,
                    large: true,
                    onTap: onStart,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    match.message,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 8,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  IconData _weaponIcon(WeaponKind kind) => switch (kind) {
    WeaponKind.electricGuitar => Icons.music_note,
    WeaponKind.heavyBass => Icons.graphic_eq,
    WeaponKind.synthSniper => Icons.multitrack_audio,
    WeaponKind.percussion => Icons.album,
  };
}

class _ShopItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _ShopItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceElevated,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 112, minHeight: 50),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            border: Border.all(
              color: AppColors.neonCyan.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppColors.neonCyan, size: 19),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.neonAmber,
                      fontSize: 7,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AirborneOverlay extends StatelessWidget {
  final int remainingSeconds;
  final VoidCallback onJump;

  const _AirborneOverlay({
    required this.remainingSeconds,
    required this.onJump,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Align(
        alignment: Alignment.center,
        child: TacticalPanel(
          accent: AppColors.neonCyan,
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.flight_takeoff,
                color: AppColors.neonCyan,
                size: 30,
              ),
              const SizedBox(height: 4),
              const Text(
                'TARIMA AÉREA',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'COMPARTIMIENTAS EN $remainingSeconds',
                style: const TextStyle(
                  color: AppColors.neonAmber,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              _HudAction(
                label: 'SALTAR AL MAPA',
                icon: Icons.arrow_downward,
                accent: AppColors.neonAmber,
                large: true,
                onTap: onJump,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusOverlay extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _StatusOverlay({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: AppColors.background.withValues(alpha: 0.72),
        child: Center(
          child: TacticalPanel(
            accent: AppColors.neonMagenta,
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 10),
                  _HudAction(
                    label: 'REINTENTAR',
                    icon: Icons.refresh,
                    accent: AppColors.neonAmber,
                    onTap: onRetry!,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BattlefieldPainter extends CustomPainter {
  final CombatMatchSnapshot match;
  final double aimX;
  final double aimY;

  const _BattlefieldPainter({
    required this.match,
    required this.aimX,
    required this.aimY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / 100;
    final scaleY = size.height / 100;
    final background = Paint()
      ..color = AppColors.background.withValues(alpha: 0.52);
    canvas.drawRect(Offset.zero & size, background);

    final grid = Paint()
      ..color = AppColors.neonCyan.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var value = 0.0; value <= 100; value += 10) {
      canvas.drawLine(
        Offset(value * scaleX, 0),
        Offset(value * scaleX, size.height),
        grid,
      );
      canvas.drawLine(
        Offset(0, value * scaleY),
        Offset(size.width, value * scaleY),
        grid,
      );
    }

    final roadPaint = Paint()
      ..color = AppColors.surfaceElevated.withValues(alpha: 0.48)
      ..strokeWidth = size.height * 0.12;
    canvas.drawLine(
      Offset(size.width * 0.5, 0),
      Offset(size.width * 0.5, size.height),
      roadPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      roadPaint,
    );

    if (match.mode == GameMode.survive) {
      final radius = match.safeRadius * math.min(scaleX, scaleY);
      final center = Offset(size.width / 2, size.height / 2);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color =
              (match.isOutsideZone ? AppColors.neonMagenta : AppColors.neonCyan)
                  .withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      if (match.isOutsideZone) {
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = AppColors.neonMagenta.withValues(alpha: 0.08),
        );
      }
    }

    for (final item in match.loot) {
      final center = Offset(item.x * scaleX, item.y * scaleY);
      canvas.drawCircle(
        center,
        6,
        Paint()
          ..color = item.kind == LootKind.rhythmShield
              ? AppColors.neonCyan
              : AppColors.neonAmber,
      );
      canvas.drawCircle(
        center,
        9,
        Paint()
          ..color = AppColors.textPrimary.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    for (final actor in match.combatants.where(
      (actor) => actor.isAlive && !actor.isPlayer,
    )) {
      final center = Offset(actor.x * scaleX, actor.y * scaleY);
      final color = match.mode == GameMode.bandDuel && actor.team == 0
          ? AppColors.neonCyan
          : AppColors.neonMagenta;
      canvas.drawCircle(
        center,
        8,
        Paint()..color = color.withValues(alpha: 0.3),
      );
      canvas.drawCircle(center, 4.5, Paint()..color = color);
      canvas.drawCircle(
        center,
        4.5,
        Paint()
          ..color = AppColors.textPrimary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    for (final shot in match.projectiles) {
      canvas.drawLine(
        Offset(shot.fromX * scaleX, shot.fromY * scaleY),
        Offset(shot.toX * scaleX, shot.toY * scaleY),
        Paint()
          ..color = shot.hostile ? AppColors.neonMagenta : AppColors.neonAmber
          ..strokeWidth = shot.weapon == WeaponKind.heavyBass ? 4 : 2
          ..strokeCap = StrokeCap.round,
      );
    }

    final reticle = Offset(aimX * scaleX, aimY * scaleY);
    final reticlePaint = Paint()
      ..color = match.eventKind == CombatEventKind.headshot
          ? AppColors.neonMagenta
          : AppColors.neonAmber
      ..strokeWidth = 2;
    canvas.drawCircle(reticle, 12, reticlePaint..style = PaintingStyle.stroke);
    canvas.drawLine(
      reticle - const Offset(17, 0),
      reticle + const Offset(17, 0),
      reticlePaint..style = PaintingStyle.stroke,
    );
    canvas.drawLine(
      reticle - const Offset(0, 17),
      reticle + const Offset(0, 17),
      reticlePaint..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _BattlefieldPainter oldDelegate) =>
      oldDelegate.match.elapsedMs != match.elapsedMs ||
      oldDelegate.match.eventSequence != match.eventSequence ||
      oldDelegate.aimX != aimX ||
      oldDelegate.aimY != aimY;
}

class _MinimapPainter extends CustomPainter {
  final CombatMatchSnapshot match;

  const _MinimapPainter(this.match);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = AppColors.background.withValues(alpha: 0.82),
    );
    if (match.mode == GameMode.survive) {
      canvas.drawCircle(
        Offset(size.width / 2, size.height / 2),
        match.safeRadius / 100 * math.min(size.width, size.height),
        Paint()
          ..color = match.isOutsideZone
              ? AppColors.neonMagenta
              : AppColors.neonCyan
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    for (final actor in match.combatants.where((actor) => actor.isAlive)) {
      canvas.drawCircle(
        Offset(actor.x / 100 * size.width, actor.y / 100 * size.height),
        actor.isPlayer ? 3 : 2,
        Paint()
          ..color = actor.isPlayer
              ? AppColors.neonAmber
              : actor.team == 0
              ? AppColors.neonCyan
              : AppColors.neonMagenta,
      );
    }
    for (final item in match.loot) {
      canvas.drawCircle(
        Offset(item.x / 100 * size.width, item.y / 100 * size.height),
        1.5,
        Paint()..color = AppColors.neonAmber,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MinimapPainter oldDelegate) =>
      oldDelegate.match.elapsedMs != match.elapsedMs ||
      oldDelegate.match.zonePhase != match.zonePhase;
}
