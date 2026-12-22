import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:kalori_takip/models/meal.dart';
import 'package:kalori_takip/services/ai_food_service.dart';

class _MockHttpClient extends Mock implements http.Client {}

Map<String, dynamic> _item(
  String name, {
  double calories = 100,
  double protein = 5,
  double carbs = 10,
  double fat = 3,
  double quantity = 1,
}) => {
  'name': name,
  'calories': calories,
  'protein': protein,
  'carbs': carbs,
  'fat': fat,
  'quantity': quantity,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockHttpClient mockClient;
  late AiFoodService service;

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
  });

  setUp(() {
    mockClient = _MockHttpClient();
    service = AiFoodService(
      client: mockClient,
      baseUrl: 'https://proxy.test/',
      appKey: 'secret',
    );
  });

  void stubResponse(Object body, {int statusCode = 200}) {
    final raw = body is String ? body : jsonEncode(body);
    when(
      () => mockClient.post(
        any(),
        headers: any(named: 'headers'),
        body: any(named: 'body'),
      ),
    ).thenAnswer((_) async => http.Response.bytes(utf8.encode(raw), statusCode));
  }

  void stubThrow(Object error) {
    when(
      () => mockClient.post(
        any(),
        headers: any(named: 'headers'),
        body: any(named: 'body'),
      ),
    ).thenThrow(error);
  }

  Future<AiFoodResult> run({
    String? text = '2 yumurta',
    List<int>? image,
    AiFoodMode mode = AiFoodMode.single,
  }) => service.analyze(
    text: text,
    imageBytes: image,
    locale: 'tr',
    now: DateTime(2026, 9, 10, 8, 5),
    mode: mode,
  );

  group('AiFoodService — analyze', () {
    test('returns AiFoodFound with name, meal type and item values', () async {
      stubResponse({
        'isFood': true,
        'name': 'Haşlanmış yumurta',
        'mealType': 'breakfast',
        'items': [_item('Haşlanmış yumurta', calories: 156, protein: 12.6)],
      });

      final result = await run();

      expect(result, isA<AiFoodFound>());
      final e = (result as AiFoodFound).estimate;
      expect(e.name, 'Haşlanmış yumurta');
      expect(e.mealType, MealType.breakfast);
      expect(e.items, hasLength(1));
      expect(e.totalCalories, closeTo(156, 0.01));
      expect(e.totalProtein, closeTo(12.6, 0.01));
    });

    test('sends mode, locale, local time, text and app key', () async {
      stubResponse({
        'isFood': true,
        'name': 'x',
        'mealType': 'lunch',
        'items': [_item('x')],
      });

      await run(mode: AiFoodMode.group);

      final captured = verify(
        () => mockClient.post(
          captureAny(),
          headers: captureAny(named: 'headers'),
          body: captureAny(named: 'body'),
        ),
      ).captured;
      expect(captured[0], Uri.parse('https://proxy.test/analyze'));
      expect((captured[1] as Map)['X-App-Key'], 'secret');
      final body = jsonDecode(captured[2] as String) as Map<String, dynamic>;
      expect(body['mode'], 'group');
      expect(body['locale'], 'tr');
      expect(body['localTime'], '08:05');
      expect(body['text'], '2 yumurta');
      expect(body.containsKey('imageBase64'), isFalse);
    });

    test('sends the image as base64 and omits empty text', () async {
      stubResponse({
        'isFood': true,
        'name': 'x',
        'mealType': 'lunch',
        'items': [_item('x')],
      });
      final bytes = [1, 2, 3, 250];

      await run(text: '  ', image: bytes);

      final body =
          jsonDecode(
                verify(
                  () => mockClient.post(
                    any(),
                    headers: any(named: 'headers'),
                    body: captureAny(named: 'body'),
                  ),
                ).captured.single
                as String,
              )
              as Map<String, dynamic>;
      expect(body['imageBase64'], base64Encode(bytes));
      expect(body['imageMime'], 'image/jpeg');
      expect(body.containsKey('text'), isFalse);
    });

    test('group totals multiply each item by its quantity', () async {
      stubResponse({
        'isFood': true,
        'name': 'Kahvaltı tabağı',
        'mealType': 'breakfast',
        'items': [
          _item('Yumurta', calories: 78, protein: 6.3, quantity: 2),
          _item('Beyaz peynir', calories: 90, protein: 5),
        ],
      });

      final e = ((await run(mode: AiFoodMode.group)) as AiFoodFound).estimate;

      expect(e.items, hasLength(2));
      expect(e.totalCalories, closeTo(246, 0.01));
      expect(e.totalProtein, closeTo(17.6, 0.01));
    });

    test('unknown meal type becomes null', () async {
      stubResponse({
        'isFood': true,
        'name': 'x',
        'mealType': 'brunch',
        'items': [_item('x')],
      });

      final e = ((await run()) as AiFoodFound).estimate;
      expect(e.mealType, isNull);
    });

    test('empty name falls back to the first item name', () async {
      stubResponse({
        'isFood': true,
        'name': '',
        'mealType': 'dinner',
        'items': [_item('Mercimek çorbası')],
      });

      final e = ((await run()) as AiFoodFound).estimate;
      expect(e.name, 'Mercimek çorbası');
    });

    test('isFood false returns AiNotFood', () async {
      stubResponse({
        'isFood': false,
        'name': '',
        'mealType': null,
        'items': [],
      });
      expect(await run(), isA<AiNotFood>());
    });

    test('no usable items returns AiNotFood', () async {
      stubResponse({
        'isFood': true,
        'name': 'x',
        'mealType': 'lunch',
        'items': [_item('  ')],
      });
      expect(await run(), isA<AiNotFood>());
    });

    test('429 returns AiRateLimited', () async {
      stubResponse({'error': 'rate_limited'}, statusCode: 429);
      expect(await run(), isA<AiRateLimited>());
    });

    test('5xx returns AiServiceError', () async {
      stubResponse({'error': 'upstream_error'}, statusCode: 502);
      expect(await run(), isA<AiServiceError>());
    });

    test('malformed JSON returns AiServiceError', () async {
      stubResponse('not json');
      expect(await run(), isA<AiServiceError>());
    });

    test('SocketException returns AiNetworkError', () async {
      stubThrow(const SocketException('offline'));
      expect(await run(), isA<AiNetworkError>());
    });

    test('TimeoutException returns AiNetworkError', () async {
      stubThrow(TimeoutException('slow'));
      expect(await run(), isA<AiNetworkError>());
    });
  });
}
