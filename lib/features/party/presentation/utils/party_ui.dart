/// First letter of [name] for avatars, or "?" for an empty name.
String initialOf(String name) =>
    name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
