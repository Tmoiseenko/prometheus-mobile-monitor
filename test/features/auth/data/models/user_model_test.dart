import 'package:flutter_test/flutter_test.dart';
import 'package:prometheus_mobile_monitor/features/auth/data/models/user_model.dart';
import 'package:prometheus_mobile_monitor/features/auth/domain/entities/user.dart';

void main() {
  group('UserModel', () {
    const tUserModel = UserModel(
      id: 'test-id-123',
      email: 'test@example.com',
      displayName: 'Test User',
      photoUrl: 'https://example.com/photo.jpg',
    );

    const tUserModelWithoutPhoto = UserModel(
      id: 'test-id-456',
      email: 'nophoto@example.com',
      displayName: 'No Photo User',
      photoUrl: null,
    );

    group('fromJson', () {
      test('should deserialize valid JSON with all fields', () {
        // Arrange
        final json = {
          'id': 'test-id-123',
          'email': 'test@example.com',
          'displayName': 'Test User',
          'photoUrl': 'https://example.com/photo.jpg',
        };

        // Act
        final result = UserModel.fromJson(json);

        // Assert
        expect(result.id, equals('test-id-123'));
        expect(result.email, equals('test@example.com'));
        expect(result.displayName, equals('Test User'));
        expect(result.photoUrl, equals('https://example.com/photo.jpg'));
      });

      test('should deserialize valid JSON with null photoUrl', () {
        // Arrange
        final json = {
          'id': 'test-id-456',
          'email': 'nophoto@example.com',
          'displayName': 'No Photo User',
          'photoUrl': null,
        };

        // Act
        final result = UserModel.fromJson(json);

        // Assert
        expect(result.id, equals('test-id-456'));
        expect(result.email, equals('nophoto@example.com'));
        expect(result.displayName, equals('No Photo User'));
        expect(result.photoUrl, isNull);
      });

      test('should deserialize valid JSON without photoUrl field', () {
        // Arrange
        final json = {
          'id': 'test-id-789',
          'email': 'missing@example.com',
          'displayName': 'Missing Photo Field',
        };

        // Act
        final result = UserModel.fromJson(json);

        // Assert
        expect(result.id, equals('test-id-789'));
        expect(result.email, equals('missing@example.com'));
        expect(result.displayName, equals('Missing Photo Field'));
        expect(result.photoUrl, isNull);
      });
    });

    group('toJson', () {
      test('should serialize UserModel with all fields to JSON', () {
        // Act
        final result = tUserModel.toJson();

        // Assert
        expect(result, isA<Map<String, dynamic>>());
        expect(result['id'], equals('test-id-123'));
        expect(result['email'], equals('test@example.com'));
        expect(result['displayName'], equals('Test User'));
        expect(result['photoUrl'], equals('https://example.com/photo.jpg'));
      });

      test('should serialize UserModel with null photoUrl to JSON', () {
        // Act
        final result = tUserModelWithoutPhoto.toJson();

        // Assert
        expect(result, isA<Map<String, dynamic>>());
        expect(result['id'], equals('test-id-456'));
        expect(result['email'], equals('nophoto@example.com'));
        expect(result['displayName'], equals('No Photo User'));
        expect(result['photoUrl'], isNull);
      });
    });

    group('round-trip serialization', () {
      test('should maintain data integrity through toJson and fromJson cycle', () {
        // Act
        final json = tUserModel.toJson();
        final result = UserModel.fromJson(json);

        // Assert
        expect(result, equals(tUserModel));
        expect(result.id, equals(tUserModel.id));
        expect(result.email, equals(tUserModel.email));
        expect(result.displayName, equals(tUserModel.displayName));
        expect(result.photoUrl, equals(tUserModel.photoUrl));
      });

      test('should maintain null photoUrl through round-trip', () {
        // Act
        final json = tUserModelWithoutPhoto.toJson();
        final result = UserModel.fromJson(json);

        // Assert
        expect(result, equals(tUserModelWithoutPhoto));
        expect(result.photoUrl, isNull);
      });
    });

    group('fromEntity', () {
      test('should create UserModel from User entity with all fields', () {
        // Arrange
        const user = User(
          id: 'entity-id-123',
          email: 'entity@example.com',
          displayName: 'Entity User',
          photoUrl: 'https://example.com/entity.jpg',
        );

        // Act
        final result = UserModel.fromEntity(user);

        // Assert
        expect(result, isA<UserModel>());
        expect(result.id, equals(user.id));
        expect(result.email, equals(user.email));
        expect(result.displayName, equals(user.displayName));
        expect(result.photoUrl, equals(user.photoUrl));
      });

      test('should create UserModel from User entity with null photoUrl', () {
        // Arrange
        const user = User(
          id: 'entity-id-456',
          email: 'entity2@example.com',
          displayName: 'Entity User 2',
          photoUrl: null,
        );

        // Act
        final result = UserModel.fromEntity(user);

        // Assert
        expect(result, isA<UserModel>());
        expect(result.id, equals(user.id));
        expect(result.email, equals(user.email));
        expect(result.displayName, equals(user.displayName));
        expect(result.photoUrl, isNull);
      });
    });

    group('inheritance', () {
      test('should be a subclass of User entity', () {
        expect(tUserModel, isA<User>());
      });

      test('should support equality comparison', () {
        const userModel1 = UserModel(
          id: 'same-id',
          email: 'same@example.com',
          displayName: 'Same User',
          photoUrl: 'https://example.com/same.jpg',
        );

        const userModel2 = UserModel(
          id: 'same-id',
          email: 'same@example.com',
          displayName: 'Same User',
          photoUrl: 'https://example.com/same.jpg',
        );

        expect(userModel1, equals(userModel2));
      });

      test('should not be equal when fields differ', () {
        const userModel1 = UserModel(
          id: 'id-1',
          email: 'user1@example.com',
          displayName: 'User 1',
          photoUrl: null,
        );

        const userModel2 = UserModel(
          id: 'id-2',
          email: 'user2@example.com',
          displayName: 'User 2',
          photoUrl: null,
        );

        expect(userModel1, isNot(equals(userModel2)));
      });
    });
  });
}
