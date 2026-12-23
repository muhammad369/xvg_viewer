/// Preserve unit case (ms and Ms differ), but ignore spacing and type case.
typedef AxisKey = ({String quantity, String unit, String? unknownSource});

final _suffix = RegExp(r'^(.*?)\s*(?:\(([^()]*)\)|\[([^\[\]]*)\])$');

AxisKey axisKey(String? label, String path) {
  final text = (label ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  final match = _suffix.firstMatch(text);
  final quantity = (match?[1] ?? text).trim().toLowerCase();
  final unit = (match?[2] ?? match?[3] ?? '').trim();
  return (
    quantity: quantity,
    unit: unit,
    unknownSource: quantity.isEmpty ? path : null,
  );
}
