import 'package:flutter_test/flutter_test.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/host.dart';

void main() {
  group('HostModel', () {
    const tHostModel = HostModel(
      id: 'host-id-123',
      serverId: 'server-id-456',
      name: 'web-server-01',
      instance: 'localhost:9100',
      labels: {
        'job': 'node_exporter',
        'env': 'production',
        'region': 'us-east-1',
      },
    );

    const tHostModelEmptyLabels = HostModel(
      id: 'host-id-789',
      serverId: 'server-id-456',
      name: 'db-server-01',
      instance: 'localhost:9101',
      labels: {},
    );

    group('fromJson', () {
      test('should deserialize valid JSON with all fields', () {
        // Arrange
        final json = {
          'id': 'host-id-123',
          'serverId': 'server-id-456',
          'name': 'web-server-01',
          'instance': 'localhost:9100',
          'labels': {
            'job': 'node_exporter',
            'env': 'production',
            'region': 'us-east-1',
          },
        };

        // Act
        final result = HostModel.fromJson(json);

        // Assert
        expect(result.id, equals('host-id-123'));
        expect(result.serverId, equals('server-id-456'));
        expect(result.name, equals('web-server-01'));
        expect(result.instance, equals('localhost:9100'));
        expect(result.labels, isA<Map<String, String>>());
        expect(result.labels['job'], equals('node_exporter'));
        expect(result.labels['env'], equals('production'));
        expect(result.labels['region'], equals('us-east-1'));
      });

      test('should deserialize valid JSON with empty labels', () {
        // Arrange
        final json = {
          'id': 'host-id-789',
          'serverId': 'server-id-456',
          'name': 'db-server-01',
          'instance': 'localhost:9101',
          'labels': {},
        };

        // Act
        final result = HostModel.fromJson(json);

        // Assert
        expect(result.id, equals('host-id-789'));
        expect(result.serverId, equals('server-id-456'));
        expect(result.name, equals('db-server-01'));
        expect(result.instance, equals('localhost:9101'));
        expect(result.labels, isEmpty);
      });

      test('should deserialize valid JSON with multiple labels', () {
        // Arrange
        final json = {
          'id': 'host-id-999',
          'serverId': 'server-id-111',
          'name': 'app-server-01',
          'instance': '192.168.1.100:9100',
          'labels': {
            'job': 'node_exporter',
            'env': 'staging',
            'region': 'eu-west-1',
            'team': 'backend',
            'version': 'v1.2.3',
          },
        };

        // Act
        final result = HostModel.fromJson(json);

        // Assert
        expect(result.labels.length, equals(5));
        expect(result.labels['job'], equals('node_exporter'));
        expect(result.labels['env'], equals('staging'));
        expect(result.labels['region'], equals('eu-west-1'));
        expect(result.labels['team'], equals('backend'));
        expect(result.labels['version'], equals('v1.2.3'));
      });
    });

    group('toJson', () {
      test('should serialize HostModel with all fields to JSON', () {
        // Act
        final result = tHostModel.toJson();

        // Assert
        expect(result, isA<Map<String, dynamic>>());
        expect(result['id'], equals('host-id-123'));
        expect(result['serverId'], equals('server-id-456'));
        expect(result['name'], equals('web-server-01'));
        expect(result['instance'], equals('localhost:9100'));
        expect(result['labels'], isA<Map<String, String>>());
        expect(result['labels']['job'], equals('node_exporter'));
        expect(result['labels']['env'], equals('production'));
        expect(result['labels']['region'], equals('us-east-1'));
      });

      test('should serialize HostModel with empty labels to JSON', () {
        // Act
        final result = tHostModelEmptyLabels.toJson();

        // Assert
        expect(result, isA<Map<String, dynamic>>());
        expect(result['id'], equals('host-id-789'));
        expect(result['serverId'], equals('server-id-456'));
        expect(result['name'], equals('db-server-01'));
        expect(result['instance'], equals('localhost:9101'));
        expect(result['labels'], isEmpty);
      });
    });

    group('round-trip serialization', () {
      test('should maintain data integrity through toJson and fromJson cycle', () {
        // Act
        final json = tHostModel.toJson();
        final result = HostModel.fromJson(json);

        // Assert
        expect(result, equals(tHostModel));
        expect(result.id, equals(tHostModel.id));
        expect(result.serverId, equals(tHostModel.serverId));
        expect(result.name, equals(tHostModel.name));
        expect(result.instance, equals(tHostModel.instance));
        expect(result.labels, equals(tHostModel.labels));
      });

      test('should maintain empty labels through round-trip', () {
        // Act
        final json = tHostModelEmptyLabels.toJson();
        final result = HostModel.fromJson(json);

        // Assert
        expect(result, equals(tHostModelEmptyLabels));
        expect(result.labels, isEmpty);
      });

      test('should maintain complex labels through round-trip', () {
        // Arrange
        const complexHost = HostModel(
          id: 'complex-id',
          serverId: 'server-id',
          name: 'complex-host',
          instance: '10.0.0.1:9100',
          labels: {
            'label1': 'value1',
            'label2': 'value2',
            'label3': 'value3',
            'special-chars': 'value_with-special.chars',
          },
        );

        // Act
        final json = complexHost.toJson();
        final result = HostModel.fromJson(json);

        // Assert
        expect(result, equals(complexHost));
        expect(result.labels['special-chars'], equals('value_with-special.chars'));
      });
    });

    group('fromEntity', () {
      test('should create HostModel from Host entity with all fields', () {
        // Arrange
        const host = Host(
          id: 'entity-id-123',
          serverId: 'entity-server-id',
          name: 'entity-host',
          instance: '192.168.1.1:9100',
          labels: {
            'job': 'node_exporter',
            'env': 'test',
          },
        );

        // Act
        final result = HostModel.fromEntity(host);

        // Assert
        expect(result, isA<HostModel>());
        expect(result.id, equals(host.id));
        expect(result.serverId, equals(host.serverId));
        expect(result.name, equals(host.name));
        expect(result.instance, equals(host.instance));
        expect(result.labels, equals(host.labels));
      });

      test('should create HostModel from Host entity with empty labels', () {
        // Arrange
        const host = Host(
          id: 'entity-id-456',
          serverId: 'entity-server-id-2',
          name: 'entity-host-2',
          instance: '192.168.1.2:9100',
          labels: {},
        );

        // Act
        final result = HostModel.fromEntity(host);

        // Assert
        expect(result, isA<HostModel>());
        expect(result.id, equals(host.id));
        expect(result.serverId, equals(host.serverId));
        expect(result.name, equals(host.name));
        expect(result.instance, equals(host.instance));
        expect(result.labels, isEmpty);
      });
    });

    group('copyWith', () {
      test('should create a copy with updated fields', () {
        // Act
        final result = tHostModel.copyWith(
          name: 'updated-host',
          instance: 'updated-instance:9200',
        );

        // Assert
        expect(result.id, equals(tHostModel.id));
        expect(result.serverId, equals(tHostModel.serverId));
        expect(result.name, equals('updated-host'));
        expect(result.instance, equals('updated-instance:9200'));
        expect(result.labels, equals(tHostModel.labels));
      });

      test('should create a copy with updated labels', () {
        // Arrange
        const newLabels = {
          'job': 'updated_job',
          'env': 'development',
        };

        // Act
        final result = tHostModel.copyWith(labels: newLabels);

        // Assert
        expect(result.id, equals(tHostModel.id));
        expect(result.serverId, equals(tHostModel.serverId));
        expect(result.name, equals(tHostModel.name));
        expect(result.instance, equals(tHostModel.instance));
        expect(result.labels, equals(newLabels));
        expect(result.labels, isNot(equals(tHostModel.labels)));
      });

      test('should create a copy with all fields unchanged when no parameters provided', () {
        // Act
        final result = tHostModel.copyWith();

        // Assert
        expect(result, equals(tHostModel));
      });
    });

    group('inheritance', () {
      test('should be a subclass of Host entity', () {
        expect(tHostModel, isA<Host>());
      });

      test('should support equality comparison', () {
        const hostModel1 = HostModel(
          id: 'same-id',
          serverId: 'same-server-id',
          name: 'same-host',
          instance: 'same-instance:9100',
          labels: {
            'job': 'node_exporter',
            'env': 'production',
          },
        );

        const hostModel2 = HostModel(
          id: 'same-id',
          serverId: 'same-server-id',
          name: 'same-host',
          instance: 'same-instance:9100',
          labels: {
            'job': 'node_exporter',
            'env': 'production',
          },
        );

        expect(hostModel1, equals(hostModel2));
      });

      test('should not be equal when fields differ', () {
        const hostModel1 = HostModel(
          id: 'id-1',
          serverId: 'server-1',
          name: 'host-1',
          instance: 'instance-1:9100',
          labels: {'env': 'prod'},
        );

        const hostModel2 = HostModel(
          id: 'id-2',
          serverId: 'server-2',
          name: 'host-2',
          instance: 'instance-2:9100',
          labels: {'env': 'dev'},
        );

        expect(hostModel1, isNot(equals(hostModel2)));
      });

      test('should not be equal when labels differ', () {
        const hostModel1 = HostModel(
          id: 'same-id',
          serverId: 'same-server',
          name: 'same-host',
          instance: 'same-instance:9100',
          labels: {'env': 'prod'},
        );

        const hostModel2 = HostModel(
          id: 'same-id',
          serverId: 'same-server',
          name: 'same-host',
          instance: 'same-instance:9100',
          labels: {'env': 'dev'},
        );

        expect(hostModel1, isNot(equals(hostModel2)));
      });
    });
  });
}
