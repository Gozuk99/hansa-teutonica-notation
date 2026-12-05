/// Thrown when text is not valid HTN.
class HtnParseException implements FormatException {
  @override
  final String message;
  final int line;
  final int column;
  HtnParseException(this.message, this.line, this.column);

  @override
  dynamic get source => null;
  @override
  int? get offset => null;

  @override
  String toString() => 'HTN syntax error at $line:$column: $message';
}
