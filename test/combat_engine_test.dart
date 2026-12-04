import 'dart:math' as math;

import 'package:beat_royale/application/game_engine/combat_engine.dart';
import 'package:beat_royale/domain/entities/combat_match.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CombatEngine', () {
    test('instrument damage uses head, torso, and limb multipliers', () {
      final guitar = instrumentCatalog[WeaponKind.electricGuitar]!;

      expect(guitar.damageFor(HitZone.head), guitar.damage * 2);
      expect(guitar.damageFor(HitZone.torso), guitar.damage);
      expect(guitar.damageFor(HitZone.limb), guitar.damage * 0.75);
    });

    test('Band Duel creates 4v4 and gates round start behind the shop', () {
      final engine = CombatEngine(mode: GameMode.bandDuel, roomId: 'test-duel');

      expect(engine.state.phase, BattlePhase.shop);
      expect(engine.state.combatants, hasLength(8));
      expect(
        engine.state.combatants.where((actor) => actor.team == 0),
        hasLength(4),
      );
      expect(
        engine.state.combatants.where((actor) => actor.team == 1),
        hasLength(4),
      );
      expect(engine.buyWeapon(WeaponKind.synthSniper), isTrue);
      expect(engine.buyRhythmShield(), isFalse);

      engine.startRound();

      expect(engine.state.phase, BattlePhase.combat);
      expect(engine.state.player.equippedWeapon, WeaponKind.synthSniper);
      expect(engine.state.player.weapons, contains(WeaponKind.electricGuitar));
    });

    test('headshots apply critical damage and respect weapon cadence', () {
      final engine = CombatEngine(
        mode: GameMode.bandDuel,
        roomId: 'test-headshot',
      );
      engine.startRound();
      final target = engine.state.opponents.first;

      expect(
        engine.fireAt(aimX: target.x, aimY: target.y, targetZone: HitZone.head),
        isTrue,
      );

      final damagedTarget = engine.state.combatants.firstWhere(
        (actor) => actor.id == target.id,
      );
      expect(damagedTarget.health, 60);
      expect(engine.state.eventKind, CombatEventKind.headshot);
      expect(engine.fireAt(aimX: target.x, aimY: target.y), isFalse);
    });

    test('Survive begins airborne, lands, and collects nearby shield loot', () {
      final engine = CombatEngine(
        mode: GameMode.survive,
        roomId: 'test-survive',
        surviveBotCount: 2,
      );

      expect(engine.state.phase, BattlePhase.airborne);
      engine.jump();
      expect(engine.state.phase, BattlePhase.combat);
      expect(engine.collectLoot('loot-4'), isTrue);
      expect(engine.state.player.shield, 35);
    });

    test('Survive keeps two instrument slots and swaps collected loot', () {
      final engine = CombatEngine(
        mode: GameMode.survive,
        roomId: 'test-loadout-swap',
        surviveBotCount: 1,
      );
      engine.jump();

      void moveNear(double x, double y) {
        for (var step = 0; step < 20; step++) {
          final player = engine.state.player;
          final dx = x - player.x;
          final dy = y - player.y;
          if (math.sqrt(dx * dx + dy * dy) <= 9) return;
          engine.tick(elapsedMs: 250, moveX: dx, moveY: dy, running: true);
        }
      }

      moveNear(25, 25);
      expect(engine.collectLoot('loot-0'), isTrue);
      expect(engine.state.player.weapons, hasLength(2));
      expect(engine.state.player.equippedWeapon, WeaponKind.heavyBass);

      moveNear(30, 76);
      expect(engine.collectLoot('loot-2'), isTrue);
      expect(engine.state.player.weapons, hasLength(2));
      expect(engine.state.player.weapons, contains(WeaponKind.percussion));
      expect(
        engine.state.player.weapons,
        isNot(contains(WeaponKind.heavyBass)),
      );
      expect(
        engine.state.loot.any(
          (drop) =>
              drop.weapon == WeaponKind.heavyBass &&
              (drop.x - engine.state.player.x).abs() < 0.001 &&
              (drop.y - engine.state.player.y).abs() < 0.001,
        ),
        isTrue,
      );
    });

    test('arena props are collision solids for player movement', () {
      final engine = CombatEngine(
        mode: GameMode.survive,
        roomId: 'test-collision',
        surviveBotCount: 1,
      );
      final wall = arenaObstacles.firstWhere(
        (obstacle) => obstacle.id == 'wall-center',
      );
      engine.jump();

      for (var step = 0; step < 20; step++) {
        final player = engine.state.player;
        final dx = wall.x - player.x;
        final dy = wall.y - player.y;
        engine.tick(elapsedMs: 250, moveX: dx, moveY: dy, running: true);
      }

      final player = engine.state.player;
      final distance = math.sqrt(
        math.pow(player.x - wall.x, 2) + math.pow(player.y - wall.y, 2),
      );
      expect(
        distance,
        greaterThanOrEqualTo(wall.collisionRadius + 1.35 - 0.01),
      );
    });

    test('safe zone shrinks and damages a player who stays outside', () {
      final engine = CombatEngine(
        mode: GameMode.survive,
        roomId: 'test-zone',
        surviveBotCount: 1,
      );
      engine.jump();

      for (var i = 0; i < 100; i++) {
        engine.tick(elapsedMs: 250, moveX: 1, running: true);
      }

      expect(engine.state.zonePhase, 2);
      expect(engine.state.safeRadius, 41);
      expect(engine.state.isOutsideZone, isTrue);
      expect(engine.state.player.health, lessThan(100));
    });
  });
}
