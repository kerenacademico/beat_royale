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
  Timer? _fireRepeatTimer;
  Timer? _combatFeedbackTimer;
  double _moveX = 0;
  double _moveY = 0;
  double _aimX = 80;
  double _aimY = 50;
  bool _running = false;
  bool _manualAiming = false;
  bool _isFiring = false;
  bool _starting = true;
  bool _resultsOpened = false;
  bool _resumeMusicOnForeground = false;
  String? _startError;
  String? _zoneAudioError;
  String? _musicError;
  String? _combatFeedback;
  late TrackAudioPlayer _musicPlayer;
  late Track _selectedTrack;
  HitZone _targetZone = HitZone.torso;
  int _lastSoundEvent = -1;
  int _lastFeedbackEvent = -1;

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
        if (!_manualAiming) _aimAtNearestOpponent();
        _checkZoneAlert();
        _checkCombatFeedback();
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
    final match = ref.read(combatControllerProvider);
    Combatant? snappedTarget;
    var closestDistance = double.infinity;
    for (final opponent in match.opponents) {
      final projected = _projectArenaPoint(
        size,
        match.player,
        opponent.x,
        opponent.y,
      );
      if (projected == null) continue;
      final dx = projected.offset.dx - localPosition.dx;
      final dy = projected.offset.dy - localPosition.dy;
      final distanceSquared = dx * dx + dy * dy;
      final snapRadius = math.max(26.0, projected.scale * 34);
      if (distanceSquared <= snapRadius * snapRadius &&
          distanceSquared < closestDistance) {
        closestDistance = distanceSquared;
        snappedTarget = opponent;
      }
    }
    final worldAim = snappedTarget == null
        ? _unprojectAim(size, match.player, localPosition)
        : Offset(snappedTarget.x, snappedTarget.y);
    setState(() {
      _aimX = worldAim.dx;
      _aimY = worldAim.dy;
      _manualAiming = true;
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
    _checkCombatFeedback();
    _checkTerminal();
  }

  void _beginFiring() {
    _fire();
    _fireRepeatTimer?.cancel();
    _fireRepeatTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _fire(),
    );
  }

  void _stopFiring() {
    _fireRepeatTimer?.cancel();
    _fireRepeatTimer = null;
  }

  void _checkCombatFeedback() {
    final match = ref.read(combatControllerProvider);
    if (match.eventSequence == _lastFeedbackEvent) return;
    _lastFeedbackEvent = match.eventSequence;

    final message = switch (match.eventKind) {
      CombatEventKind.headshot => '¡HEADSHOT! · CABEZA ×2',
      CombatEventKind.hit => switch (match.lastHitZone) {
        HitZone.head => 'IMPACTO EN CABEZA · ×2',
        HitZone.torso => 'IMPACTO EN TORSO · ×1',
        HitZone.limb => 'IMPACTO EN EXTREMIDADES · ×0.75',
        null => 'IMPACTO SÓNICO',
      },
      CombatEventKind.elimination => match.message,
      CombatEventKind.zoneWarning => 'ZONA DE BAJO · ¡REGRESA!',
      CombatEventKind.shot || CombatEventKind.info => null,
    };
    if (message == null) return;

    _combatFeedbackTimer?.cancel();
    setState(() => _combatFeedback = message);
    _combatFeedbackTimer = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => _combatFeedback = null);
    });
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
    _fireRepeatTimer?.cancel();
    _combatFeedbackTimer?.cancel();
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
          assetPath: GameAssets.battleMapGround,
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
                      child: _BattlefieldScene(
                        match: match,
                        aimX: _aimX,
                        aimY: _aimY,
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
                      top: 94,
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
                  if (_combatFeedback != null)
                    Positioned(
                      top: 62,
                      left: 16,
                      right: 16,
                      child: Center(
                        child: TacticalPanel(
                          accent: _combatFeedback!.contains('ZONA')
                              ? AppColors.neonMagenta
                              : AppColors.neonAmber,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Text(
                            _combatFeedback!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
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
                      onFireStart: _beginFiring,
                      onFireEnd: _stopFiring,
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
    final accent = match.isOutsideZone
        ? AppColors.neonMagenta
        : AppColors.neonCyan;
    return Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: accent, width: 2),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.3), blurRadius: 8),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            GameAssets.battleMapGround,
            fit: BoxFit.cover,
            cacheWidth: 256,
            errorBuilder: (context, error, stackTrace) =>
                const ColoredBox(color: AppColors.surface),
          ),
          CustomPaint(painter: _MinimapPainter(match)),
        ],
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
    const width = 138.0;
    const height = 190.0;
    final left = ((size.width - width) / 2).clamp(0.0, size.width - width);
    final top = (size.height * 0.52).clamp(0.0, size.height - height);
    return Positioned(
      left: left.toDouble(),
      top: top.toDouble(),
      width: width,
      height: height,
      child: IgnorePointer(
        child: Opacity(
          opacity: player.isAlive ? 1 : 0.45,
          child: Avatar3DView(
            loadout: loadout,
            height: height,
            action: action,
            showFrame: false,
            thirdPerson: true,
            heading: player.heading,
          ),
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
  final VoidCallback onFireStart;
  final VoidCallback onFireEnd;
  final VoidCallback onJump;
  final VoidCallback onCrouch;
  final VoidCallback onChangeTargetZone;
  final ValueChanged<WeaponKind> onEquip;
  final VoidCallback onDrop;
  final ValueChanged<String> onCollect;

  const _ActionCluster({
    required this.match,
    required this.targetZone,
    required this.onFireStart,
    required this.onFireEnd,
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
            for (var index = 0; index < 2; index++)
              Padding(
                padding: const EdgeInsets.only(left: 5),
                child: _WeaponSlot(
                  number: index + 1,
                  weapon: index < player.weapons.length
                      ? player.weapons[index]
                      : null,
                  selected:
                      index < player.weapons.length &&
                      player.weapons[index] == player.equippedWeapon,
                  onTap: index < player.weapons.length
                      ? () => onEquip(player.weapons[index])
                      : null,
                ),
              ),
            const SizedBox(width: 5),
            _HudAction(
              label: 'SOLTAR',
              icon: Icons.remove_circle_outline,
              accent: AppColors.textSecondary,
              compact: true,
              onTap: player.weapons.length > 1 ? onDrop : null,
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
              circular: true,
            ),
            const SizedBox(width: 6),
            _HudAction(
              label: 'SALTAR',
              icon: Icons.north,
              accent: AppColors.neonAmber,
              onTap: onJump,
              circular: true,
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
                  onTap: null,
                  onPressStart: onFireStart,
                  onPressEnd: onFireEnd,
                  circular: true,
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
  final int number;
  final WeaponKind? weapon;
  final bool selected;
  final VoidCallback? onTap;

  const _WeaponSlot({
    required this.number,
    required this.weapon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AppColors.neonAmber
        : weapon == null
        ? AppColors.textSecondary
        : AppColors.neonCyan;
    return _HudAction(
      label: '$number · ${weapon == null ? 'VACÍO' : _weaponLabel(weapon!)}',
      icon: weapon == null ? Icons.add : _weaponIcon(weapon!),
      accent: color,
      compact: true,
      onTap: onTap,
    );
  }

  String _weaponLabel(WeaponKind kind) => switch (kind) {
    WeaponKind.electricGuitar => 'GUITAR',
    WeaponKind.heavyBass => 'BAJO',
    WeaponKind.synthSniper => 'SYNTH',
    WeaponKind.percussion => 'PERC.',
  };

  IconData _weaponIcon(WeaponKind kind) => switch (kind) {
    WeaponKind.electricGuitar => Icons.music_note,
    WeaponKind.heavyBass => Icons.graphic_eq,
    WeaponKind.synthSniper => Icons.multitrack_audio,
    WeaponKind.percussion => Icons.album,
  };
}

class _HudAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;
  final bool compact;
  final bool large;
  final bool circular;
  final VoidCallback? onPressStart;
  final VoidCallback? onPressEnd;

  const _HudAction({
    required this.label,
    required this.icon,
    required this.accent,
    required this.onTap,
    this.compact = false,
    this.large = false,
    this.circular = false,
    this.onPressStart,
    this.onPressEnd,
  });

  @override
  Widget build(BuildContext context) {
    final width = large
        ? 94.0
        : compact
        ? 72.0
        : circular
        ? 64.0
        : 78.0;
    final height = large
        ? 94.0
        : compact
        ? 38.0
        : circular
        ? 64.0
        : 56.0;
    final side = BorderSide(color: accent.withValues(alpha: 0.85), width: 1.4);
    final shape = circular || large
        ? CircleBorder(side: side)
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: side,
          );
    return Semantics(
      button: true,
      enabled: onTap != null || onPressStart != null,
      label: label,
      child: Material(
        color: AppColors.background.withValues(alpha: 0.78),
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: shape,
          onTap: onPressStart == null ? onTap : null,
          onTapDown: onPressStart == null ? null : (_) => onPressStart!(),
          onTapUp: onPressEnd == null ? null : (_) => onPressEnd!(),
          onTapCancel: onPressEnd,
          child: Container(
            width: width,
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            decoration: ShapeDecoration(
              color: AppColors.background.withValues(alpha: 0.78),
              shape: shape,
            ),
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
                    '${match.credits} CRÉDITOS  ·  PRIMERO A 3',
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

class _BattlefieldScene extends StatelessWidget {
  final CombatMatchSnapshot match;
  final double aimX;
  final double aimY;

  const _BattlefieldScene({
    required this.match,
    required this.aimX,
    required this.aimY,
  });

  @override
  Widget build(BuildContext context) {
    final player = match.player;
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF162431), Color(0xFF5C7180), Color(0xFF263D35)],
              stops: [0, 0.28, 1],
            ),
          ),
        ),
        Positioned.fill(
          child: ClipPath(
            clipper: const _GroundPlaneClipper(),
            child: Transform.translate(
              offset: Offset((50 - player.x) * 4, (50 - player.y) * 2.2),
              child: Transform.rotate(
                alignment: Alignment.center,
                angle: -player.heading,
                child: Transform.scale(
                  scale: 1.55,
                  child: Image.asset(
                    GameAssets.battleMapGround,
                    fit: BoxFit.cover,
                    cacheWidth: 1536,
                    errorBuilder: (context, error, stackTrace) =>
                        const ColoredBox(color: AppColors.surface),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _BattlefieldPainter(match: match, aimX: aimX, aimY: aimY),
          ),
        ),
      ],
    );
  }
}

class _GroundPlaneClipper extends CustomClipper<Path> {
  const _GroundPlaneClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width * 0.38, size.height * 0.28)
    ..lineTo(size.width * 0.62, size.height * 0.28)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(covariant _GroundPlaneClipper oldClipper) => false;
}

class _PerspectivePoint {
  final Offset offset;
  final double scale;

  const _PerspectivePoint(this.offset, this.scale);
}

_PerspectivePoint? _projectArenaPoint(
  Size size,
  Combatant camera,
  double worldX,
  double worldY,
) {
  final relativeX = worldX - camera.x;
  final relativeY = worldY - camera.y;
  final cosine = math.cos(camera.heading);
  final sine = math.sin(camera.heading);
  final forward = relativeX * cosine + relativeY * sine;
  if (forward < -2 || forward > 105) return null;

  final lateral = -relativeX * sine + relativeY * cosine;
  final depth = forward + 12;
  final horizon = size.height * 0.28;
  final focalLength = size.width * 0.72;
  final verticalFactor = (12 / depth).clamp(0.0, 1.0);
  final scale = (34 / (forward + 10)).clamp(0.24, 2.0).toDouble();
  return _PerspectivePoint(
    Offset(
      size.width / 2 + lateral * focalLength / depth,
      horizon + (size.height - horizon) * verticalFactor,
    ),
    scale,
  );
}

Offset _unprojectAim(Size size, Combatant camera, Offset screenPoint) {
  final horizon = size.height * 0.28;
  final floorHeight = size.height - horizon;
  final screenDepth = (screenPoint.dy - horizon) / floorHeight;
  final depth = (12 / screenDepth).clamp(12.0, 117.0);
  final forward = depth - 12;
  final lateral =
      (screenPoint.dx - size.width / 2) * depth / (size.width * 0.72);
  final cosine = math.cos(camera.heading);
  final sine = math.sin(camera.heading);
  return Offset(
    (camera.x + forward * cosine - lateral * sine).clamp(0.0, 100.0).toDouble(),
    (camera.y + forward * sine + lateral * cosine).clamp(0.0, 100.0).toDouble(),
  );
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
    final horizon = size.height * 0.28;
    final player = match.player;
    final guidePaint = Paint()
      ..color = AppColors.neonCyan.withValues(alpha: 0.16)
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(0, horizon),
      Offset(size.width, horizon),
      Paint()..color = AppColors.textPrimary.withValues(alpha: 0.45),
    );
    for (var index = -4; index <= 4; index++) {
      canvas.drawLine(
        Offset(size.width / 2 + index * 3, horizon),
        Offset(size.width / 2 + index * size.width * 0.16, size.height),
        guidePaint,
      );
    }
    for (var index = 1; index <= 8; index++) {
      final progress = index / 8;
      final y = horizon + (size.height - horizon) * progress * progress;
      canvas.drawLine(
        Offset.zero.translate(0, y),
        Offset(size.width, y),
        guidePaint,
      );
    }

    if (match.mode == GameMode.survive) {
      _paintSafeZone(canvas, size, player);
      if (match.isOutsideZone) {
        canvas.drawRect(
          Offset(0, horizon) & Size(size.width, size.height - horizon),
          Paint()..color = AppColors.neonMagenta.withValues(alpha: 0.08),
        );
      }
    }

    for (final obstacle in match.obstacles) {
      _paintObstacle(canvas, size, player, obstacle);
    }
    for (final item in match.loot) {
      _paintLoot(canvas, size, player, item);
    }
    for (final actor in match.combatants.where(
      (actor) => actor.isAlive && !actor.isPlayer,
    )) {
      _paintActor(canvas, size, player, actor);
    }
    for (final shot in match.projectiles) {
      final start = _projectArenaPoint(size, player, shot.fromX, shot.fromY);
      final end = _projectArenaPoint(size, player, shot.toX, shot.toY);
      if (start == null || end == null) continue;
      canvas.drawLine(
        start.offset,
        end.offset,
        Paint()
          ..color = shot.hostile ? AppColors.neonMagenta : AppColors.neonAmber
          ..strokeWidth =
              (shot.weapon == WeaponKind.heavyBass ? 4 : 2) * end.scale
          ..strokeCap = StrokeCap.round,
      );
    }

    final reticle =
        _projectArenaPoint(size, player, aimX, aimY)?.offset ??
        Offset(size.width / 2, horizon + (size.height - horizon) * 0.55);
    final reticlePaint = Paint()
      ..color = match.eventKind == CombatEventKind.headshot
          ? AppColors.neonMagenta
          : AppColors.neonAmber
      ..strokeWidth = 2;
    canvas.drawCircle(reticle, 12, reticlePaint..style = PaintingStyle.stroke);
    canvas.drawLine(
      reticle - const Offset(17, 0),
      reticle + const Offset(17, 0),
      reticlePaint,
    );
    canvas.drawLine(
      reticle - const Offset(0, 17),
      reticle + const Offset(0, 17),
      reticlePaint,
    );
  }

  void _paintSafeZone(Canvas canvas, Size size, Combatant player) {
    final path = Path();
    var segmentStarted = false;
    for (var index = 0; index <= 64; index++) {
      final angle = index * math.pi * 2 / 64;
      final point = _projectArenaPoint(
        size,
        player,
        50 + math.cos(angle) * match.safeRadius,
        50 + math.sin(angle) * match.safeRadius,
      );
      if (point == null) {
        segmentStarted = false;
      } else if (segmentStarted) {
        path.lineTo(point.offset.dx, point.offset.dy);
      } else {
        path.moveTo(point.offset.dx, point.offset.dy);
        segmentStarted = true;
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color =
            (match.isOutsideZone ? AppColors.neonMagenta : AppColors.neonCyan)
                .withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _paintObstacle(
    Canvas canvas,
    Size size,
    Combatant camera,
    ArenaObstacle obstacle,
  ) {
    final point = _projectArenaPoint(size, camera, obstacle.x, obstacle.y);
    if (point == null) return;
    final scale = point.scale;
    final base = point.offset;
    final radius = obstacle.collisionRadius;
    canvas.drawOval(
      Rect.fromCenter(
        center: base.translate(0, 2 * scale),
        width: radius * 9 * scale,
        height: radius * 2.5 * scale,
      ),
      Paint()..color = AppColors.background.withValues(alpha: 0.48),
    );

    switch (obstacle.kind) {
      case ArenaObstacleKind.house:
        final width = radius * 8 * scale;
        final height = radius * 5 * scale;
        final body = Rect.fromLTWH(
          base.dx - width / 2,
          base.dy - height,
          width,
          height,
        );
        canvas.drawRect(body, Paint()..color = const Color(0xFF77624A));
        canvas.drawRect(
          Rect.fromLTWH(
            body.left + width * 0.12,
            body.top + height * 0.25,
            width * 0.18,
            height * 0.2,
          ),
          Paint()..color = const Color(0xFF8FD3D1),
        );
        final roof = Path()
          ..moveTo(body.left - width * 0.08, body.top + height * 0.08)
          ..lineTo(base.dx, body.top - height * 0.42)
          ..lineTo(body.right + width * 0.08, body.top + height * 0.08)
          ..close();
        canvas.drawPath(roof, Paint()..color = const Color(0xFF423941));
      case ArenaObstacleKind.wall:
        final wall = Rect.fromLTWH(
          base.dx - radius * 5 * scale,
          base.dy - radius * 2.1 * scale,
          radius * 10 * scale,
          radius * 2.1 * scale,
        );
        canvas.drawRect(wall, Paint()..color = const Color(0xFF9A8C75));
        canvas.drawLine(
          wall.topLeft,
          wall.topRight,
          Paint()
            ..color = AppColors.textPrimary.withValues(alpha: 0.65)
            ..strokeWidth = math.max(1, scale * 1.4),
        );
      case ArenaObstacleKind.tree:
        canvas.drawRect(
          Rect.fromLTWH(
            base.dx - scale * 2,
            base.dy - radius * 5 * scale,
            scale * 4,
            radius * 5 * scale,
          ),
          Paint()..color = const Color(0xFF584633),
        );
        canvas.drawCircle(
          base.translate(0, -radius * 5 * scale),
          radius * 3.2 * scale,
          Paint()..color = const Color(0xFF39734B),
        );
        canvas.drawCircle(
          base.translate(-radius * scale, -radius * 4.5 * scale),
          radius * 1.8 * scale,
          Paint()..color = const Color(0xFF55945B),
        );
      case ArenaObstacleKind.supplyCrate:
        final crate = Rect.fromCenter(
          center: base.translate(0, -radius * 2 * scale),
          width: radius * 4 * scale,
          height: radius * 4 * scale,
        );
        canvas.drawRect(crate, Paint()..color = AppColors.neonAmber);
        canvas.drawRect(
          crate,
          Paint()
            ..color = AppColors.background
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, scale),
        );
        canvas.drawLine(
          crate.topLeft,
          crate.bottomRight,
          Paint()
            ..color = AppColors.background
            ..strokeWidth = math.max(1, scale),
        );
    }
  }

  void _paintLoot(Canvas canvas, Size size, Combatant camera, LootDrop loot) {
    final point = _projectArenaPoint(size, camera, loot.x, loot.y);
    if (point == null) return;
    final box = Rect.fromCenter(
      center: point.offset.translate(0, -4 * point.scale),
      width: 12 * point.scale,
      height: 10 * point.scale,
    );
    final color = loot.kind == LootKind.rhythmShield
        ? AppColors.neonCyan
        : AppColors.neonAmber;
    canvas.drawRect(box, Paint()..color = color);
    canvas.drawRect(
      box,
      Paint()
        ..color = AppColors.textPrimary
        ..style = PaintingStyle.stroke,
    );
  }

  void _paintActor(
    Canvas canvas,
    Size size,
    Combatant camera,
    Combatant actor,
  ) {
    final point = _projectArenaPoint(size, camera, actor.x, actor.y);
    if (point == null) return;
    final base = point.offset;
    final scale = point.scale;
    final color = match.mode == GameMode.bandDuel && actor.team == 0
        ? AppColors.neonCyan
        : AppColors.neonMagenta;
    final figureHeight = 42 * scale;
    final headRadius = 4.2 * scale;
    final head = base.translate(0, -figureHeight + headRadius);
    final body = Rect.fromCenter(
      center: base.translate(0, -figureHeight * 0.49),
      width: 10 * scale,
      height: 16 * scale,
    );

    canvas.drawOval(
      Rect.fromCenter(center: base, width: 17 * scale, height: 5 * scale),
      Paint()..color = AppColors.background.withValues(alpha: 0.62),
    );
    canvas.drawCircle(head, headRadius, Paint()..color = color);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(3 * scale)),
      Paint()..color = color,
    );
    final limbs = Paint()
      ..color = AppColors.textPrimary.withValues(alpha: 0.85)
      ..strokeWidth = math.max(1.2, 2 * scale)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      body.bottomLeft,
      base.translate(-4 * scale, -2 * scale),
      limbs,
    );
    canvas.drawLine(
      body.bottomRight,
      base.translate(4 * scale, -2 * scale),
      limbs,
    );
    canvas.drawLine(
      body.centerLeft,
      body.centerLeft.translate(-5 * scale, 4 * scale),
      limbs,
    );
    canvas.drawLine(
      body.centerRight,
      body.centerRight.translate(7 * scale, 2 * scale),
      Paint()
        ..color = AppColors.neonAmber
        ..strokeWidth = math.max(1, scale),
    );

    final barWidth = (28 * scale).clamp(12.0, 46.0);
    final healthBar = Rect.fromLTWH(
      base.dx - barWidth / 2,
      head.dy - 9 * scale,
      barWidth,
      math.max(2, 3 * scale),
    );
    canvas.drawRect(
      healthBar,
      Paint()..color = AppColors.background.withValues(alpha: 0.85),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        healthBar.left,
        healthBar.top,
        healthBar.width * (actor.health / 100).clamp(0.0, 1.0),
        healthBar.height,
      ),
      Paint()..color = color,
    );
    final label = TextPainter(
      text: TextSpan(
        text: actor.name,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: (7 * scale).clamp(5.0, 9.0),
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: 70);
    label.paint(canvas, Offset(base.dx - label.width / 2, base.dy + 3 * scale));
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
      Paint()..color = AppColors.background.withValues(alpha: 0.32),
    );
    for (final obstacle in match.obstacles) {
      final point = Offset(
        obstacle.x / 100 * size.width,
        obstacle.y / 100 * size.height,
      );
      final radius = math.max(1.2, obstacle.collisionRadius / 100 * size.width);
      canvas.drawCircle(point, radius, Paint()..color = Colors.white70);
    }
    if (match.mode == GameMode.survive) {
      canvas.drawCircle(
        Offset(size.width / 2, size.height / 2),
        match.safeRadius / 100 * math.min(size.width, size.height),
        Paint()
          ..color = match.isOutsideZone
              ? AppColors.neonMagenta
              : AppColors.neonCyan
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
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
