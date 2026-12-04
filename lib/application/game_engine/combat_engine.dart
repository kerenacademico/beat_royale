import 'dart:math' as math;

import '../../domain/entities/combat_match.dart';

class CombatEngine {
  static const int _mapSize = 100;
  static const int _airborneDurationMs = 8000;
  static const int _zoneIntervalMs = 25000;
  static const double _minimumZoneRadius = 16;
  static const double _botDamageScale = 0.22;
  static const int _weaponSlotCount = 2;
  static const double _actorCollisionRadius = 1.35;

  final GameMode mode;
  final String roomId;
  final math.Random _random;
  late List<Combatant> _actors;
  late List<LootDrop> _loot;
  final Map<String, int> _nextShotAtMs = {};
  final Map<String, int> _jumpRemainingMs = {};
  List<ProjectileTrace> _projectiles = [];
  late CombatMatchSnapshot _state;
  BattlePhase _phase;
  int _elapsedMs = 0;
  int _combatElapsedMs = 0;
  int _airborneElapsedMs = 0;
  int _botThinkRemainderMs = 0;
  int _zoneDamageRemainderMs = 0;
  int _roundNumber = 1;
  int _team0Rounds = 0;
  int _team1Rounds = 0;
  int _credits = 800;
  int _kills = 0;
  int _zonePhase = 0;
  double _safeRadius = 49;
  bool _isOutsideZone = false;
  String _message = '';
  CombatEventKind _eventKind = CombatEventKind.info;
  HitZone? _lastHitZone;
  int _eventSequence = 0;
  int _projectileSequence = 0;

  CombatEngine({
    required this.mode,
    required this.roomId,
    int seed = 41,
    int surviveBotCount = 11,
  }) : _random = math.Random(seed),
       _phase = mode == GameMode.survive
           ? BattlePhase.airborne
           : BattlePhase.shop {
    _actors = _createActors(mode, surviveBotCount);
    _loot = _createLoot(mode);
    _publish(
      mode == GameMode.survive
          ? 'ESCENARIO AÉREO · PREPÁRATE PARA SALTAR'
          : 'TIENDA MUSICAL · COMPRA TU EQUIPO',
    );
  }

  CombatMatchSnapshot get state => _state;

  void startRound() {
    if (_phase != BattlePhase.shop) return;
    _phase = BattlePhase.combat;
    _roundNumber = _team0Rounds + _team1Rounds + 1;
    _projectiles = [];
    _nextShotAtMs.clear();
    for (var index = 0; index < _actors.length; index++) {
      final actor = _actors[index];
      final isAlly = actor.team == 0;
      final positionIndex = isAlly
          ? index
          : index - _actors.indexWhere((candidate) => candidate.team == 1);
      _actors[index] = actor.copyWith(
        x: isAlly ? 25.0 + positionIndex : 64.0,
        y: 20 + positionIndex * 20,
        health: 100,
        shield: actor.isPlayer ? actor.shield : 0,
        isAlive: true,
        isCrouching: false,
        isJumping: false,
        slowRemainingMs: 0,
      );
    }
    _publish('RONDA $_roundNumber · ¡A COMBATIR!');
  }

  bool buyWeapon(WeaponKind kind) {
    if (_phase != BattlePhase.shop) return false;
    final player = _player;
    final spec = instrumentCatalog[kind]!;
    if (player.weapons.contains(kind)) {
      _publish('${spec.name} YA EQUIPADO');
      return false;
    }
    if (player.weapons.length >= _weaponSlotCount) {
      _publish('2 RANURAS OCUPADAS · CAMBIA EQUIPO EN PARTIDA');
      return false;
    }
    if (_credits < spec.price) {
      _publish('CRÉDITOS INSUFICIENTES');
      return false;
    }
    _credits -= spec.price;
    _replaceActor(
      player.copyWith(weapons: [...player.weapons, kind], equippedWeapon: kind),
    );
    _publish('${spec.name} COMPRADO', eventKind: CombatEventKind.info);
    return true;
  }

  bool buyRhythmShield() {
    const price = 250;
    if (_phase != BattlePhase.shop || _credits < price) return false;
    _credits -= price;
    _replaceActor(_player.copyWith(shield: math.min(100, _player.shield + 45)));
    _publish('ESCUDO DE RITMO +45', eventKind: CombatEventKind.info);
    return true;
  }

  void jump() {
    if (_phase == BattlePhase.airborne) {
      _phase = BattlePhase.combat;
      _combatElapsedMs = 0;
      final player = _player;
      _replaceActor(
        player.copyWith(
          x: 50 + (_random.nextDouble() * 12 - 6),
          y: 50 + (_random.nextDouble() * 12 - 6),
        ),
      );
      _publish('ATERRIZAJE · BUSCA EQUIPO', eventKind: CombatEventKind.info);
      return;
    }
    if (_phase != BattlePhase.combat || _player.isJumping) return;
    _jumpRemainingMs[_player.id] = 650;
    _replaceActor(_player.copyWith(isJumping: true));
    _publish('SALTO', eventKind: CombatEventKind.info);
  }

  void toggleCrouch() {
    if (_phase != BattlePhase.combat) return;
    _replaceActor(_player.copyWith(isCrouching: !_player.isCrouching));
    _publish(
      _player.isCrouching ? 'AGACHADO' : 'DE PIE',
      eventKind: CombatEventKind.info,
    );
  }

  bool equipWeapon(WeaponKind kind) {
    if (_phase != BattlePhase.combat || !_player.weapons.contains(kind)) {
      return false;
    }
    _replaceActor(_player.copyWith(equippedWeapon: kind));
    _publish('${instrumentCatalog[kind]!.name} EQUIPADO');
    return true;
  }

  bool dropEquippedWeapon() {
    final player = _player;
    if (_phase != BattlePhase.combat || player.weapons.length <= 1) {
      return false;
    }
    final dropped = player.equippedWeapon;
    final remaining = player.weapons.where((kind) => kind != dropped).toList();
    _replaceActor(
      player.copyWith(weapons: remaining, equippedWeapon: remaining.first),
    );
    _loot.add(
      LootDrop(
        id: 'drop-${_eventSequence + 1}',
        kind: LootKind.instrument,
        weapon: dropped,
        x: player.x,
        y: player.y,
      ),
    );
    _publish('${instrumentCatalog[dropped]!.name} SOLTADO');
    return true;
  }

  bool collectLoot(String lootId) {
    if (_phase != BattlePhase.combat) return false;
    final index = _loot.indexWhere((item) => item.id == lootId);
    if (index < 0) return false;
    final item = _loot[index];
    if (_distance(_player.x, _player.y, item.x, item.y) > 9) return false;
    if (item.kind == LootKind.rhythmShield) {
      _replaceActor(
        _player.copyWith(shield: math.min(100, _player.shield + 35)),
      );
      _message = 'ESCUDO DE RITMO +35';
    } else {
      final weapon = item.weapon!;
      final inventory = [..._player.weapons];
      if (!inventory.contains(weapon)) {
        if (inventory.length >= _weaponSlotCount) {
          final replaced = _player.equippedWeapon;
          inventory.remove(replaced);
          _loot.add(
            LootDrop(
              id: 'drop-${_eventSequence + 1}',
              kind: LootKind.instrument,
              weapon: replaced,
              x: _player.x,
              y: _player.y,
            ),
          );
        }
        inventory.add(weapon);
      }
      _replaceActor(
        _player.copyWith(weapons: inventory, equippedWeapon: weapon),
      );
      _message = '${instrumentCatalog[weapon]!.name} RECOGIDO';
    }
    _loot.removeAt(index);
    _publish(_message);
    return true;
  }

  bool fireAt({
    double? aimX,
    double? aimY,
    HitZone targetZone = HitZone.torso,
  }) {
    if (_phase != BattlePhase.combat || !_player.isAlive) return false;
    final player = _player;
    final weapon = instrumentCatalog[player.equippedWeapon]!;
    final nextShot = _nextShotAtMs[player.id] ?? 0;
    if (_elapsedMs < nextShot) return false;
    _nextShotAtMs[player.id] = _elapsedMs + weapon.cooldownMs;

    final impactX = (aimX ?? _nearestOpponent?.x ?? player.x).clamp(
      0.0,
      _mapSize.toDouble(),
    );
    final impactY = (aimY ?? _nearestOpponent?.y ?? player.y).clamp(
      0.0,
      _mapSize.toDouble(),
    );
    final targets =
        _actors.where((actor) {
          if (!actor.isAlive || actor.team == player.team) return false;
          final inRange =
              _distance(player.x, player.y, actor.x, actor.y) <= weapon.range;
          if (!inRange) return false;
          if (weapon.splashRadius == 0 && !_hasClearShot(player, actor)) {
            return false;
          }
          if (weapon.splashRadius > 0) {
            return _distance(impactX, impactY, actor.x, actor.y) <=
                weapon.splashRadius + 2;
          }
          return _distance(impactX, impactY, actor.x, actor.y) <=
              weapon.aimAssistRadius + 2;
        }).toList()..sort(
          (a, b) => _distance(
            impactX,
            impactY,
            a.x,
            a.y,
          ).compareTo(_distance(impactX, impactY, b.x, b.y)),
        );

    if (targets.isEmpty) {
      _publish('DISPARO · SIN OBJETIVO', eventKind: CombatEventKind.shot);
      return true;
    }

    final target = targets.first;
    _addProjectile(player, target, player.equippedWeapon, hostile: false);
    final isAreaWeapon = weapon.splashRadius > 0;
    for (final hitTarget in isAreaWeapon ? targets : [target]) {
      final zone = hitTarget.id == target.id ? targetZone : HitZone.torso;
      _applyDamage(
        hitTarget,
        weapon.damageFor(zone),
        zone,
        attacker: player,
        slowDurationMs: weapon.slowDurationMs,
      );
    }
    if (_phase == BattlePhase.combat) {
      _publish(
        targetZone == HitZone.head ? '¡HEADSHOT!' : 'IMPACTO SÓNICO',
        eventKind: targetZone == HitZone.head
            ? CombatEventKind.headshot
            : CombatEventKind.hit,
        hitZone: targetZone,
      );
    }
    _checkMatchEnd();
    if (_state.phase != _phase) {
      _publish(_message, eventKind: _eventKind, hitZone: _lastHitZone);
    }
    return true;
  }

  void tick({
    required int elapsedMs,
    double moveX = 0,
    double moveY = 0,
    bool running = false,
  }) {
    final delta = elapsedMs.clamp(0, 250);
    if (delta == 0) return;
    _elapsedMs += delta;
    _decayProjectiles(delta);
    _decayMovementStates(delta);

    if (_phase == BattlePhase.airborne) {
      _airborneElapsedMs += delta;
      if (_airborneElapsedMs >= _airborneDurationMs) jump();
      _publish(
        _message,
        eventKind: _eventKind,
        hitZone: _lastHitZone,
        notify: false,
      );
      return;
    }
    if (_phase != BattlePhase.combat) return;

    _combatElapsedMs += delta;
    _movePlayer(moveX, moveY, running, delta);
    if (_mode == GameMode.survive) _updateSafeZone(delta);
    _botThinkRemainderMs += delta;
    while (_botThinkRemainderMs >= 500 && _phase == BattlePhase.combat) {
      _botThinkRemainderMs -= 500;
      _thinkBots();
    }
    _checkMatchEnd();
    _publish(
      _message,
      eventKind: _eventKind,
      hitZone: _lastHitZone,
      notify: false,
    );
  }

  void _movePlayer(double x, double y, bool running, int deltaMs) {
    final player = _player;
    final magnitude = math.sqrt(x * x + y * y);
    if (magnitude < 0.05) return;
    final normalizedX = x / math.max(1, magnitude);
    final normalizedY = y / math.max(1, magnitude);
    var speed = player.isCrouching ? 10.0 : (running ? 29.0 : 19.0);
    if (player.slowRemainingMs > 0) speed *= 0.55;
    final seconds = deltaMs / 1000;
    final deltaX = normalizedX * speed * seconds;
    final deltaY = normalizedY * speed * seconds;
    final nextPosition = _moveAroundObstacles(player, deltaX, deltaY);
    if (nextPosition == null) return;
    _replaceActor(
      player.copyWith(
        x: nextPosition.$1,
        y: nextPosition.$2,
        heading: math.atan2(normalizedY, normalizedX),
      ),
    );
  }

  (double, double)? _moveAroundObstacles(
    Combatant actor,
    double deltaX,
    double deltaY,
  ) {
    final targetX = (actor.x + deltaX).clamp(2.0, _mapSize - 2.0).toDouble();
    final targetY = (actor.y + deltaY).clamp(2.0, _mapSize - 2.0).toDouble();
    final candidates =
        <(double, double)>[
              (targetX, targetY),
              (targetX, actor.y),
              (actor.x, targetY),
              (actor.x - deltaY, actor.y + deltaX),
              (actor.x + deltaY, actor.y - deltaX),
            ]
            .where(
              (point) => _canTraverse(actor.x, actor.y, point.$1, point.$2),
            )
            .toList();
    if (candidates.isEmpty) return null;
    candidates.sort(
      (a, b) => _distance(
        a.$1,
        a.$2,
        targetX,
        targetY,
      ).compareTo(_distance(b.$1, b.$2, targetX, targetY)),
    );
    return candidates.first;
  }

  bool _canOccupy(double x, double y) {
    if (x < 2 || x > _mapSize - 2 || y < 2 || y > _mapSize - 2) {
      return false;
    }
    return arenaObstacles.every(
      (obstacle) =>
          _distance(x, y, obstacle.x, obstacle.y) >=
          obstacle.collisionRadius + _actorCollisionRadius,
    );
  }

  bool _canTraverse(double fromX, double fromY, double toX, double toY) {
    if (!_canOccupy(toX, toY)) return false;
    final deltaX = toX - fromX;
    final deltaY = toY - fromY;
    final lengthSquared = deltaX * deltaX + deltaY * deltaY;
    for (final obstacle in arenaObstacles) {
      final clearance = obstacle.collisionRadius + _actorCollisionRadius;
      final startDistance = _distance(fromX, fromY, obstacle.x, obstacle.y);
      if (startDistance < clearance) {
        final endDistance = _distance(toX, toY, obstacle.x, obstacle.y);
        if (endDistance < startDistance) return false;
        continue;
      }
      if (lengthSquared == 0) continue;
      final projection =
          (((obstacle.x - fromX) * deltaX) + ((obstacle.y - fromY) * deltaY)) /
          lengthSquared;
      final t = projection.clamp(0.0, 1.0);
      final closestX = fromX + t * deltaX;
      final closestY = fromY + t * deltaY;
      if (_distance(closestX, closestY, obstacle.x, obstacle.y) < clearance) {
        return false;
      }
    }
    return true;
  }

  bool _hasClearShot(Combatant source, Combatant target) {
    final directionX = target.x - source.x;
    final directionY = target.y - source.y;
    final lengthSquared = directionX * directionX + directionY * directionY;
    if (lengthSquared == 0) return true;

    for (final obstacle in arenaObstacles) {
      final projection =
          (((obstacle.x - source.x) * directionX) +
              ((obstacle.y - source.y) * directionY)) /
          lengthSquared;
      if (projection <= 0 || projection >= 1) continue;
      final closestX = source.x + projection * directionX;
      final closestY = source.y + projection * directionY;
      if (_distance(closestX, closestY, obstacle.x, obstacle.y) <
          obstacle.collisionRadius) {
        return false;
      }
    }
    return true;
  }

  void _thinkBots() {
    final active = _actors.where((actor) => actor.isAlive && !actor.isPlayer);
    for (final bot in active.toList()) {
      final target =
          _actors
              .where((actor) => actor.isAlive && actor.team != bot.team)
              .toList()
            ..sort(
              (a, b) => _distance(
                bot.x,
                bot.y,
                a.x,
                a.y,
              ).compareTo(_distance(bot.x, bot.y, b.x, b.y)),
            );
      if (target.isEmpty) continue;
      final opponent = target.first;
      final weapon = instrumentCatalog[bot.equippedWeapon]!;
      final distance = _distance(bot.x, bot.y, opponent.x, opponent.y);
      final heading = math.atan2(opponent.y - bot.y, opponent.x - bot.x);
      var firingBot = bot;
      if (distance > weapon.range * 0.65) {
        final step = math.min(2.2, distance);
        final nextPosition = _moveAroundObstacles(
          bot,
          (opponent.x - bot.x) / distance * step,
          (opponent.y - bot.y) / distance * step,
        );
        if (nextPosition != null) {
          firingBot = bot.copyWith(
            x: nextPosition.$1,
            y: nextPosition.$2,
            heading: heading,
          );
          _replaceActor(firingBot);
        }
      } else {
        firingBot = bot.copyWith(heading: heading);
        _replaceActor(firingBot);
      }
      final nextShot = _nextShotAtMs[bot.id] ?? 0;
      if (distance > weapon.range ||
          _elapsedMs < nextShot ||
          !_hasClearShot(firingBot, opponent)) {
        continue;
      }
      _nextShotAtMs[bot.id] =
          _elapsedMs + math.max(1500, weapon.cooldownMs * 3);
      if (_random.nextDouble() > 0.78) continue;
      _addProjectile(firingBot, opponent, bot.equippedWeapon, hostile: true);
      final zone = _random.nextInt(10) == 0 ? HitZone.head : HitZone.torso;
      _applyDamage(
        opponent,
        weapon.damageFor(zone) * _botDamageScale,
        zone,
        attacker: bot,
        slowDurationMs: 0,
      );
    }
  }

  void _updateSafeZone(int delta) {
    final phase = 1 + (_combatElapsedMs ~/ _zoneIntervalMs);
    _zonePhase = math.min(5, phase);
    _safeRadius = math.max(_minimumZoneRadius, 49 - (_zonePhase - 1) * 8);
    final player = _player;
    final outside = _distance(player.x, player.y, 50, 50) > _safeRadius;
    final zoneChanged = outside != _isOutsideZone;
    _isOutsideZone = outside;
    if (!outside) {
      _zoneDamageRemainderMs = 0;
      if (zoneChanged) {
        _publish('DENTRO DE ZONA SEGURA', eventKind: CombatEventKind.info);
      }
      return;
    }
    _zoneDamageRemainderMs += delta;
    while (_zoneDamageRemainderMs >= 500) {
      _zoneDamageRemainderMs -= 500;
      _applyDamage(
        _player,
        3,
        HitZone.torso,
        attacker: null,
        slowDurationMs: 0,
      );
    }
    for (final bot in _actors.where(
      (actor) => actor.isAlive && !actor.isPlayer,
    )) {
      if (_distance(bot.x, bot.y, 50, 50) > _safeRadius) {
        _applyDamage(
          bot,
          3 * delta / 1000,
          HitZone.torso,
          attacker: null,
          slowDurationMs: 0,
        );
      }
    }
    if (zoneChanged) {
      _publish(
        'ZONA DE BAJO · ¡REGRESA!',
        eventKind: CombatEventKind.zoneWarning,
      );
    }
  }

  void _applyDamage(
    Combatant target,
    double damage,
    HitZone zone, {
    required Combatant? attacker,
    required int slowDurationMs,
  }) {
    final current = _actorById(target.id);
    if (!current.isAlive) return;
    final incoming = current.isPlayer && current.isCrouching
        ? damage * 0.75
        : damage;
    final absorbed = math.min(current.shield, incoming);
    final remaining = incoming - absorbed;
    final nextHealth = math.max(0, current.health - remaining).toDouble();
    final killed = nextHealth <= 0;
    final next = current.copyWith(
      health: nextHealth,
      shield: current.shield - absorbed,
      isAlive: !killed,
      slowRemainingMs: math.max(current.slowRemainingMs, slowDurationMs),
    );
    _replaceActor(next);
    if (killed && attacker?.isPlayer == true) _kills++;
    _message = zone == HitZone.head ? 'IMPACTO CRÍTICO' : 'IMPACTO SÓNICO';
    _eventKind = zone == HitZone.head
        ? CombatEventKind.headshot
        : CombatEventKind.hit;
    _lastHitZone = zone;
    _eventSequence++;
    if (killed) {
      _message = '${current.name} ELIMINADO';
      _eventKind = CombatEventKind.elimination;
      _eventSequence++;
    } else {
      _lastHitZone = zone;
    }
  }

  void _addProjectile(
    Combatant source,
    Combatant target,
    WeaponKind weapon, {
    required bool hostile,
  }) {
    _projectiles.add(
      ProjectileTrace(
        id: ++_projectileSequence,
        fromX: source.x,
        fromY: source.y,
        toX: target.x,
        toY: target.y,
        weapon: weapon,
        hostile: hostile,
        remainingMs: 240,
      ),
    );
  }

  void _decayProjectiles(int delta) {
    _projectiles = _projectiles
        .map((shot) => shot.copyWith(remainingMs: shot.remainingMs - delta))
        .where((shot) => shot.remainingMs > 0)
        .toList();
  }

  void _decayMovementStates(int delta) {
    for (final actor in _actors.toList()) {
      final jumpRemaining = _jumpRemainingMs[actor.id];
      if (jumpRemaining != null) {
        final next = jumpRemaining - delta;
        if (next <= 0) {
          _jumpRemainingMs.remove(actor.id);
          _replaceActor(actor.copyWith(isJumping: false));
        } else {
          _jumpRemainingMs[actor.id] = next;
        }
      }
      if (actor.slowRemainingMs > 0) {
        _replaceActor(
          _actorById(actor.id).copyWith(
            slowRemainingMs: math.max(0, actor.slowRemainingMs - delta),
          ),
        );
      }
    }
  }

  void _checkMatchEnd() {
    if (_phase != BattlePhase.combat) return;
    if (_mode == GameMode.bandDuel) {
      final team0Alive = _actors.any(
        (actor) => actor.team == 0 && actor.isAlive,
      );
      final team1Alive = _actors.any(
        (actor) => actor.team == 1 && actor.isAlive,
      );
      if (team0Alive && team1Alive) return;
      if (team0Alive) {
        _team0Rounds++;
        _credits += 450;
        _message = 'RONDA $_roundNumber PARA TU BANDA';
        _phase = _team0Rounds >= 3 ? BattlePhase.victory : BattlePhase.shop;
      } else {
        _team1Rounds++;
        _credits += 300;
        _message = 'RONDA $_roundNumber PARA EL RIVAL';
        _phase = _team1Rounds >= 3 ? BattlePhase.eliminated : BattlePhase.shop;
      }
      _eventKind = CombatEventKind.info;
      _eventSequence++;
      return;
    }
    final playerAlive = _player.isAlive;
    final opponentsAlive = _actors.any(
      (actor) => !actor.isPlayer && actor.isAlive,
    );
    if (!playerAlive) {
      _phase = BattlePhase.eliminated;
      _message = 'ELIMINADO · ZONA DE BAJO';
      _eventKind = CombatEventKind.elimination;
      _eventSequence++;
    } else if (!opponentsAlive) {
      _phase = BattlePhase.victory;
      _message = 'SUPERVIVIENTE · ZONA CONQUISTADA';
      _eventKind = CombatEventKind.info;
      _eventSequence++;
    }
  }

  List<Combatant> _createActors(GameMode mode, int surviveBotCount) {
    final actors = <Combatant>[
      _newActor(
        id: 'player-local',
        name: 'PLAYER 001',
        team: 0,
        isPlayer: true,
        x: mode == GameMode.survive ? 50 : 14,
        y: mode == GameMode.survive ? 50 : 50,
        weapon: WeaponKind.electricGuitar,
      ),
    ];
    if (mode == GameMode.bandDuel) {
      for (var i = 0; i < 3; i++) {
        actors.add(
          _newActor(
            id: 'ally-$i',
            name: 'ALIADO ${i + 1}',
            team: 0,
            isPlayer: false,
            x: 26.0 + i,
            y: 20 + (i + 1) * 20,
            weapon: WeaponKind.electricGuitar,
          ),
        );
      }
      for (var i = 0; i < 4; i++) {
        actors.add(
          _newActor(
            id: 'enemy-$i',
            name: 'RIVAL ${i + 1}',
            team: 1,
            isPlayer: false,
            x: 64,
            y: 20 + i * 20,
            weapon: WeaponKind.values[(i + 1) % WeaponKind.values.length],
          ),
        );
      }
    } else {
      final count = surviveBotCount.clamp(1, 24);
      for (var i = 0; i < count; i++) {
        final angle = 2 * math.pi * i / count;
        actors.add(
          _newActor(
            id: 'bot-$i',
            name: 'BOT ${i + 1}',
            team: i + 1,
            isPlayer: false,
            x: 50 + math.cos(angle) * 35,
            y: 50 + math.sin(angle) * 35,
            weapon: WeaponKind.values[(i + 1) % WeaponKind.values.length],
          ),
        );
      }
    }
    return actors;
  }

  Combatant _newActor({
    required String id,
    required String name,
    required int team,
    required bool isPlayer,
    required double x,
    required double y,
    required WeaponKind weapon,
  }) {
    return Combatant(
      id: id,
      name: name,
      team: team,
      isPlayer: isPlayer,
      x: x,
      y: y,
      heading: 0,
      health: 100,
      shield: 0,
      isAlive: true,
      isCrouching: false,
      isJumping: false,
      slowRemainingMs: 0,
      weapons: [weapon],
      equippedWeapon: weapon,
    );
  }

  List<LootDrop> _createLoot(GameMode mode) {
    if (mode != GameMode.survive) return [];
    const positions = [
      (25.0, 25.0, WeaponKind.heavyBass),
      (72.0, 28.0, WeaponKind.synthSniper),
      (30.0, 76.0, WeaponKind.percussion),
      (76.0, 72.0, WeaponKind.electricGuitar),
      (50.0, 50.0, WeaponKind.heavyBass),
      (18.0, 52.0, WeaponKind.synthSniper),
    ];
    return [
      for (var i = 0; i < positions.length; i++)
        LootDrop(
          id: 'loot-$i',
          kind: i == 4 ? LootKind.rhythmShield : LootKind.instrument,
          weapon: positions[i].$3,
          x: positions[i].$1,
          y: positions[i].$2,
        ),
    ];
  }

  void _replaceActor(Combatant actor) {
    final index = _actors.indexWhere((candidate) => candidate.id == actor.id);
    if (index >= 0) _actors[index] = actor;
  }

  Combatant _actorById(String id) =>
      _actors.firstWhere((actor) => actor.id == id);

  Combatant get _player => _actors.firstWhere((actor) => actor.isPlayer);

  Combatant? get _nearestOpponent {
    final opponents =
        _actors
            .where((actor) => actor.isAlive && actor.team != _player.team)
            .toList()
          ..sort(
            (a, b) => _distance(
              _player.x,
              _player.y,
              a.x,
              a.y,
            ).compareTo(_distance(_player.x, _player.y, b.x, b.y)),
          );
    return opponents.isEmpty ? null : opponents.first;
  }

  GameMode get _mode => mode;

  double _distance(double x1, double y1, double x2, double y2) =>
      math.sqrt(math.pow(x2 - x1, 2) + math.pow(y2 - y1, 2));

  void _publish(
    String message, {
    CombatEventKind eventKind = CombatEventKind.info,
    HitZone? hitZone,
    bool notify = true,
  }) {
    _message = message;
    _eventKind = eventKind;
    _lastHitZone = hitZone;
    if (notify) _eventSequence++;
    _state = CombatMatchSnapshot(
      mode: mode,
      phase: _phase,
      roomId: roomId,
      playerId: 'player-local',
      combatants: List.unmodifiable(_actors),
      obstacles: arenaObstacles,
      loot: List.unmodifiable(_loot),
      projectiles: List.unmodifiable(_projectiles),
      roundNumber: _roundNumber,
      team0Rounds: _team0Rounds,
      team1Rounds: _team1Rounds,
      credits: _credits,
      elapsedMs: _elapsedMs,
      safeRadius: _safeRadius,
      zonePhase: _zonePhase,
      isOutsideZone: _isOutsideZone,
      kills: _kills,
      message: _message,
      eventKind: _eventKind,
      lastHitZone: _lastHitZone,
      eventSequence: _eventSequence,
    );
  }
}
