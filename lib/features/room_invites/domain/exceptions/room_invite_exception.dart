class RoomInviteException implements Exception {
  const RoomInviteException(this.message);

  final String message;

  @override
  String toString() => message;
}
