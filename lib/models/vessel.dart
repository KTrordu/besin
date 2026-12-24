import '../utils/number_input.dart';

/// A pot or bowl whose empty weight is known, so that it can be taken off the
/// weight on the scale. Records only keep the net grams: changing or deleting
/// a vessel never changes them.
class Vessel {
  const Vessel({required this.id, required this.name, required this.grams});

  final String id;
  final String name;

  /// Weight of the empty vessel.
  final double grams;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'grams': grams};

  factory Vessel.fromJson(Map<String, dynamic> json) => Vessel(
    id: json['id'] as String,
    name: json['name'] as String,
    grams:
        positiveFromJson(json['grams']) ??
        (throw const FormatException('vessel_weight')),
  );
}
