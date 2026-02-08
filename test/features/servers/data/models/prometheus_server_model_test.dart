import 'package:flutter_test/flutter_test.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';

void main() {
  group('PrometheusServerModel', () {
    final tDateTime = DateTime(2024, 1, 15, 10, 30, 0);
    final tPrometheusServerModel = PrometheusServerModel(
      id: 'server-id-123',
      url: 'https://prometheus.example.com',
      name: 'Production Server',
      isAvailable: true,
      lastChecked: tDateTime,
    );

    const tPrometheusServerModelWithoutLastChecked = PrometheusServerModel(
      id: 'server-id-456',
      url: 'https://prometheus2.example.com',
      name: 'Development Server',
      isAvailable: false,
      lastChecked: null,
    );

    group('fromJson', () {
      test('should deserialize valid JSON with all fields', () {
        // Arrange
        final json = {
          'id': 'server-id-123',
          'url': 'https://prometheus.example.com',
          'name': 'Production Server',
          'isAvailable': true,
          'lastChecked': '2024-01-15T10:30:00.000',
        };

        // Act
        final result = PrometheusServerModel.fromJson(json);

        // Assert
        expect(result.id, equals('server-id-123'));
        expect(result.url, equals('https://prometheus.example.com'));
        expect(result.name, equals('Production Server'));
        expect(result.isAvailable, equals(true));
        expect(result.lastChecked, equals(DateTime(2024, 1, 15, 10, 30, 0)));
      });

      test('should deserialize valid JSON with null lastChecked', () {
        // Arrange
        final json = {
          'id': 'server-id-456',
          'url': 'https://prometheus2.example.com',
          'name': 'Development Server',
          'isAvailable': false,
          'lastChecked': null,
        };

        // Act
        final result = PrometheusServerModel.fromJson(json);

        // Assert
        expect(result.id, equals('server-id-456'));
        expect(result.url, equals('https://prometheus2.example.com'));
        expect(result.name, equals('Development Server'));
        expect(result.isAvailable, equals(false));
        expect(result.lastChecked, isNull);
      });

      test('should deserialize valid JSON without lastChecked field', () {
        // Arrange
        final json = {
          'id': 'server-id-789',
          'url': 'https://prometheus3.example.com',
          'name': 'Test Server',
          'isAvailable': true,
        };

        // Act
        final result = PrometheusServerModel.fromJson(json);

        // Assert
        expect(result.id, equals('server-id-789'));
        expect(result.url, equals('https://prometheus3.example.com'));
        expect(result.name, equals('Test Server'));
        expect(result.isAvailable, equals(true));
        expect(result.lastChecked, isNull);
      });
    });

    group('toJson', () {
      test('should serialize PrometheusServerModel with all fields to JSON', () {
        // Act
        final result = tPrometheusServerModel.toJson();

        // Assert
        expect(result, isA<Map<String, dynamic>>());
        expect(result['id'], equals('server-id-123'));
        expect(result['url'], equals('https://prometheus.example.com'));
        expect(result['name'], equals('Production Server'));
        expect(result['isAvailable'], equals(true));
        expect(result['lastChecked'], equals('2024-01-15T10:30:00.000'));
      });

      test('should serialize PrometheusServerModel with null lastChecked to JSON', () {
        // Act
        final result = tPrometheusServerModelWithoutLastChecked.toJson();

        // Assert
        expect(result, isA<Map<String, dynamic>>());
        expect(result['id'], equals('server-id-456'));
        expect(result['url'], equals('https://prometheus2.example.com'));
        expect(result['name'], equals('Development Server'));
        expect(result['isAvailable'], equals(false));
        expect(result['lastChecked'], isNull);
      });
    });

    group('round-trip serialization', () {
      test('should maintain data integrity through toJson and fromJson cycle', () {
        // Act
        final json = tPrometheusServerModel.toJson();
        final result = PrometheusServerModel.fromJson(json);

        // Assert
        expect(result, equals(tPrometheusServerModel));
        expect(result.id, equals(tPrometheusServerModel.id));
        expect(result.url, equals(tPrometheusServerModel.url));
        expect(result.name, equals(tPrometheusServerModel.name));
        expect(result.isAvailable, equals(tPrometheusServerModel.isAvailable));
        expect(result.lastChecked, equals(tPrometheusServerModel.lastChecked));
      });

      test('should maintain null lastChecked through round-trip', () {
        // Act
        final json = tPrometheusServerModelWithoutLastChecked.toJson();
        final result = PrometheusServerModel.fromJson(json);

        // Assert
        expect(result, equals(tPrometheusServerModelWithoutLastChecked));
        expect(result.lastChecked, isNull);
      });
    });

    group('fromEntity', () {
      test('should create PrometheusServerModel from PrometheusServer entity with all fields', () {
        // Arrange
        final server = PrometheusServer(
          id: 'entity-id-123',
          url: 'https://entity.example.com',
          name: 'Entity Server',
          isAvailable: true,
          lastChecked: tDateTime,
        );

        // Act
        final result = PrometheusServerModel.fromEntity(server);

        // Assert
        expect(result, isA<PrometheusServerModel>());
        expect(result.id, equals(server.id));
        expect(result.url, equals(server.url));
        expect(result.name, equals(server.name));
        expect(result.isAvailable, equals(server.isAvailable));
        expect(result.lastChecked, equals(server.lastChecked));
      });

      test('should create PrometheusServerModel from PrometheusServer entity with null lastChecked', () {
        // Arrange
        const server = PrometheusServer(
          id: 'entity-id-456',
          url: 'https://entity2.example.com',
          name: 'Entity Server 2',
          isAvailable: false,
          lastChecked: null,
        );

        // Act
        final result = PrometheusServerModel.fromEntity(server);

        // Assert
        expect(result, isA<PrometheusServerModel>());
        expect(result.id, equals(server.id));
        expect(result.url, equals(server.url));
        expect(result.name, equals(server.name));
        expect(result.isAvailable, equals(server.isAvailable));
        expect(result.lastChecked, isNull);
      });
    });

    group('copyWith', () {
      test('should create a copy with updated fields', () {
        // Act
        final result = tPrometheusServerModel.copyWith(
          name: 'Updated Server',
          isAvailable: false,
        );

        // Assert
        expect(result.id, equals(tPrometheusServerModel.id));
        expect(result.url, equals(tPrometheusServerModel.url));
        expect(result.name, equals('Updated Server'));
        expect(result.isAvailable, equals(false));
        expect(result.lastChecked, equals(tPrometheusServerModel.lastChecked));
      });

      test('should create a copy with all fields unchanged when no parameters provided', () {
        // Act
        final result = tPrometheusServerModel.copyWith();

        // Assert
        expect(result, equals(tPrometheusServerModel));
      });
    });

    group('inheritance', () {
      test('should be a subclass of PrometheusServer entity', () {
        expect(tPrometheusServerModel, isA<PrometheusServer>());
      });

      test('should support equality comparison', () {
        final serverModel1 = PrometheusServerModel(
          id: 'same-id',
          url: 'https://same.example.com',
          name: 'Same Server',
          isAvailable: true,
          lastChecked: tDateTime,
        );

        final serverModel2 = PrometheusServerModel(
          id: 'same-id',
          url: 'https://same.example.com',
          name: 'Same Server',
          isAvailable: true,
          lastChecked: tDateTime,
        );

        expect(serverModel1, equals(serverModel2));
      });

      test('should not be equal when fields differ', () {
        final serverModel1 = PrometheusServerModel(
          id: 'id-1',
          url: 'https://server1.example.com',
          name: 'Server 1',
          isAvailable: true,
          lastChecked: tDateTime,
        );

        final serverModel2 = PrometheusServerModel(
          id: 'id-2',
          url: 'https://server2.example.com',
          name: 'Server 2',
          isAvailable: false,
          lastChecked: null,
        );

        expect(serverModel1, isNot(equals(serverModel2)));
      });
    });
  });
}
