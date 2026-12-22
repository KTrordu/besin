import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/meal.dart';

/// `single` asks for one combined entry, `group` for one item per food.
enum AiFoodMode { single, group }

/// One food in an AI estimate. Values are per serving; [quantity] is the
/// serving multiplier (same convention as [MealItem]).
class AiFoodItem {
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double quantity;

  const AiFoodItem({
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.quantity = 1.0,
  });

  factory AiFoodItem.fromJson(Map<String, dynamic> json) {
    double parse(String key) {
      final v = (json[key] as num?)?.toDouble() ?? 0;
      return v < 0 ? 0 : v;
    }

    final qty = parse('quantity');
    return AiFoodItem(
      name: (json['name'] as String?)?.trim() ?? '',
      calories: parse('calories'),
      protein: parse('protein'),
      carbs: parse('carbs'),
      fat: parse('fat'),
      quantity: qty > 0 ? qty : 1.0,
    );
  }
}

class AiFoodEstimate {
  final String name;

  /// Null when the model returned no usable meal type; callers keep their
  /// current selection in that case.
  final MealType? mealType;
  final List<AiFoodItem> items;

  const AiFoodEstimate({
    required this.name,
    required this.mealType,
    required this.items,
  });

  double get totalCalories =>
      items.fold(0.0, (s, i) => s + i.calories * i.quantity);
  double get totalProtein =>
      items.fold(0.0, (s, i) => s + i.protein * i.quantity);
  double get totalCarbs => items.fold(0.0, (s, i) => s + i.carbs * i.quantity);
  double get totalFat => items.fold(0.0, (s, i) => s + i.fat * i.quantity);
}

sealed class AiFoodResult {}

class AiFoodFound extends AiFoodResult {
  final AiFoodEstimate estimate;
  AiFoodFound(this.estimate);
}

class AiNotFood extends AiFoodResult {}

class AiRateLimited extends AiFoodResult {}

/// The proxy answered but could not produce an estimate (5xx, bad auth,
/// malformed response).
class AiServiceError extends AiFoodResult {}

class AiNetworkError extends AiFoodResult {}

class AiFoodService {
  static const _envProxyUrl = String.fromEnvironment('AI_PROXY_URL');
  static const _envAppKey = String.fromEnvironment('AI_APP_KEY');
  static const _timeout = Duration(seconds: 30);

  /// The AI card is only shown when the app was built with a proxy URL.
  static bool get isConfigured => _envProxyUrl.isNotEmpty;

  final http.Client _client;
  final String _baseUrl;
  final String _appKey;

  AiFoodService({http.Client? client, String? baseUrl, String? appKey})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? _envProxyUrl,
      _appKey = appKey ?? _envAppKey;

  Future<AiFoodResult> analyze({
    String? text,
    List<int>? imageBytes,
    String imageMime = 'image/jpeg',
    required String locale,
    required DateTime now,
    AiFoodMode mode = AiFoodMode.single,
  }) async {
    try {
      final base = _baseUrl.endsWith('/')
          ? _baseUrl.substring(0, _baseUrl.length - 1)
          : _baseUrl;
      final trimmed = text?.trim() ?? '';
      final body = <String, dynamic>{
        'mode': mode.name,
        'locale': locale,
        'localTime':
            '${now.hour.toString().padLeft(2, '0')}:'
            '${now.minute.toString().padLeft(2, '0')}',
        if (trimmed.isNotEmpty) 'text': trimmed,
        if (imageBytes != null) ...{
          'imageBase64': base64Encode(imageBytes),
          'imageMime': imageMime,
        },
      };

      final response = await _client
          .post(
            Uri.parse('$base/analyze'),
            headers: {'Content-Type': 'application/json', 'X-App-Key': _appKey},
            body: jsonEncode(body),
          )
          .timeout(_timeout);

      if (response.statusCode == 429) return AiRateLimited();
      if (response.statusCode != 200) return AiServiceError();

      final json =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (json['isFood'] != true) return AiNotFood();

      final items =
          (json['items'] as List<dynamic>?)
              ?.map((i) => AiFoodItem.fromJson(i as Map<String, dynamic>))
              .where((i) => i.name.isNotEmpty)
              .toList() ??
          const <AiFoodItem>[];
      if (items.isEmpty) return AiNotFood();

      final name = (json['name'] as String?)?.trim() ?? '';
      return AiFoodFound(
        AiFoodEstimate(
          name: name.isNotEmpty ? name : items.first.name,
          mealType: MealType.values.asNameMap()[json['mealType']],
          items: items,
        ),
      );
    } on SocketException {
      return AiNetworkError();
    } on TimeoutException {
      return AiNetworkError();
    } on http.ClientException {
      return AiNetworkError();
    } catch (_) {
      return AiServiceError();
    }
  }
}
