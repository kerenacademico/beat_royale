import '../../domain/entities/player_profile.dart';

abstract interface class PlayerIdentityRepository {
  Future<PlayerProfile> currentPlayer();

  Future<PlayerProfile> signInWithGoogle();
}
