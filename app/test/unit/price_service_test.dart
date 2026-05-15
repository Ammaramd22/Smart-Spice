import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_spice/services/price_service.dart';

void main() {
  group('PriceService Tests', () {
    test('fetchSpices returns list of spices on 200', () async {
      final mockClient = MockClient((request) async {
        return http.Response(jsonEncode(['Cinnamon', 'Pepper']), 200);
      });

      final service = PriceService(client: mockClient);
      final spices = await service.fetchSpices();

      expect(spices, ['Cinnamon', 'Pepper']);
    });

    test('fetchSpices throws exception on error code', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Error', 500);
      });

      final service = PriceService(client: mockClient);

      expect(() => service.fetchSpices(), throwsException);
    });

    test('predictNext returns Map on 200', () async {
      final mockClient = MockClient((request) async {
        return http.Response(jsonEncode({
          'spice': 'Cinnamon',
          'prediction_rs_per_kg': 1500.0
        }), 200);
      });

      final service = PriceService(client: mockClient);
      final result = await service.predictNext('Cinnamon');

      expect(result['spice'], 'Cinnamon');
      expect(result['prediction_rs_per_kg'], 1500.0);
    });
  });
}
