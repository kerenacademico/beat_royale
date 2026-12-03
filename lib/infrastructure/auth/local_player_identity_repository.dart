import '../../application/ports/player_identity_repository.dart';
import '../../domain/entities/player_profile.dart';

class LocalPlayerIdentityRepository implements PlayerIdentityRepository {
  static const _player = PlayerProfile(
    id: 'player-local',
    displayName: 'PLAYER 001',
    photoUrl: null,
    wins: 0,
  );

  @override
  Future<PlayerProfile> currentPlayer() async => _player;

  @override
  Future<PlayerProfile> signInWithGoogle() {
    return Future.error(
      UnsupportedError(
        'Google Sign-In requiere un adaptador y configuración OAuth de Android.',
      ),
    );
  }
}
