/// The class code in what someone typed, scanned or opened: the code itself,
/// `https://…/join/CODE` or `codingo://join/CODE`. Null when there is none.
String? classCodeIn(String text) {
  var code = text.trim();
  if (code.contains('/')) {
    final uri = Uri.tryParse(code);
    if (uri == null) return null;
    // In codingo://join/CODE, "join" is the host.
    final parts = [uri.host, ...uri.pathSegments];
    final join = parts.lastIndexOf('join');
    if (join < 0 || join + 1 >= parts.length) return null;
    code = parts[join + 1];
  }
  code = code.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
  return RegExp(r'^[2-9A-Z]{4,20}$').hasMatch(code) ? code : null;
}
