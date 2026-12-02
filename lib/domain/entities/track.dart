class Track {
  final String id;
  final String title;
  final String artist;
  final String assetPath;
  final double bpm;
  final int durationMs;

  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.assetPath,
    required this.bpm,
    required this.durationMs,
  });

  double get msPerBeat => 60000.0 / bpm;
}