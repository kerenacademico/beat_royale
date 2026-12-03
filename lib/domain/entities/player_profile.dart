class PlayerProfile {
  final String id;
  final String displayName;
  final String? photoUrl;
  final int wins;

  const PlayerProfile({
    required this.id,
    required this.displayName,
    required this.photoUrl,
    required this.wins,
  });
}
