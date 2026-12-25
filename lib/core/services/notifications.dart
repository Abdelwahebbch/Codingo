/// Notifications about class missions on this phone.
abstract interface class Notifications {
  /// Whether they are wanted and allowed.
  Future<bool> areOn();

  /// Asks for permission when needed. Returns whether they are on now.
  Future<bool> turnOn();
  Future<void> turnOff();

  /// Tells the server about this phone again, without asking anything.
  Future<void> refresh();

  /// For a player who signed out: this phone gets no more of their messages.
  Future<void> forgetPhone();

  /// The ids of the classes whose notification was tapped.
  Stream<String> get openedClasses;
}
