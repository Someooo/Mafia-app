class OnlineGameException implements Exception {
  const OnlineGameException(this.message);

  final String message;

  @override
  String toString() => message;
}
