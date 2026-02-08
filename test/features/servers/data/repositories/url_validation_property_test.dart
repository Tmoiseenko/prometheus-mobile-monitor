import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:dartz/dartz.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/repositories/server_repository.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';

@GenerateMocks([LocalStorageService, PrometheusApiClient])
import 'url_validation_property_test.mocks.dart';

void main() {
  group('Property Test: URL Validation', () {
    late ServerRepository repository;
    late MockLocalStorageService mockStorageService;
    late MockPrometheusApiClient mockApiClient;
    final faker = Faker();
    final random = Random();

    setUp(() {
      mockStorageService = MockLocalStorageService();
      mockApiClient = MockPrometheusApiClient();
      repository = ServerRepository(
        storageService: mockStorageService,
        apiClient: mockApiClient,
      );
    });

    /// Helper function to generate valid HTTP/HTTPS URLs
    String generateValidUrl() {
      final schemes = ['http', 'https'];
      final scheme = schemes[random.nextInt(schemes.length)];
      
      // Generate various valid URL formats
      final formats = [
        () => '$scheme://${faker.internet.domainName()}',
        () => '$scheme://${faker.internet.domainName()}:${faker.randomGenerator.integer(65535, min: 1024)}',
        () => '$scheme://${faker.internet.ipv4Address()}',
        () => '$scheme://${faker.internet.ipv4Address()}:${faker.randomGenerator.integer(65535, min: 1024)}',
        () => '$scheme://localhost',
        () => '$scheme://localhost:${faker.randomGenerator.integer(65535, min: 1024)}',
        () => '$scheme://${faker.internet.domainName()}/path',
        () => '$scheme://${faker.internet.domainName()}/path/to/resource',
      ];
      
      return formats[random.nextInt(formats.length)]();
    }

    /// Helper function to generate invalid URLs
    String generateInvalidUrl() {
      final invalidFormats = [
        // Missing scheme
        () => faker.internet.domainName(),
        () => '${faker.internet.ipv4Address()}:9090',
        () => 'localhost:9090',
        
        // Invalid schemes
        () => 'ftp://${faker.internet.domainName()}',
        () => 'file://${faker.internet.domainName()}',
        () => 'ws://${faker.internet.domainName()}',
        () => 'ssh://${faker.internet.domainName()}',
        
        // Malformed URLs (empty authority)
        () => 'http://',
        () => 'https://',
        () => 'http:/',
        () => 'http:',
        () => '://${faker.internet.domainName()}',
        () => 'http///${faker.internet.domainName()}',
        
        // Empty or whitespace
        () => '',
        () => '   ',
        () => '\t',
        () => '\n',
        
        // URLs with spaces
        () => 'http://${faker.internet.domainName()} with spaces',
        () => ' http://${faker.internet.domainName()}',
        () => 'http://${faker.internet.domainName()} ',
        
        // Just text
        () => faker.lorem.word(),
        () => faker.lorem.sentence(),
        
        // Missing authority
        () => 'http:///path',
        () => 'https:///path',
      ];
      
      return invalidFormats[random.nextInt(invalidFormats.length)]();
    }

    // Feature: prometheus-mobile-monitor, Property 3: Валидация URL сервера
    // **Validates: Requirements 2.3**
    test(
      'for any string, '
      'URL validation should return true only for strings matching HTTP/HTTPS URL format '
      'and false for all others',
      () async {
        // Run property test 100 times
        for (int i = 0; i < 100; i++) {
          // Test with valid URLs
          final validUrl = generateValidUrl();
          
          // Mock storage to avoid actual persistence
          when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});
          when(mockApiClient.checkHealth(any)).thenAnswer(
            (_) async => const Right(true),
          );
          
          // Attempt to add server with valid URL
          final validResult = await repository.addServer(validUrl, faker.company.name());
          
          // Property 1: Valid URLs should be accepted
          expect(
            validResult.isRight(),
            isTrue,
            reason: 'Iteration $i: Valid URL should be accepted\nURL: $validUrl',
          );
          
          // Test with invalid URLs
          final invalidUrl = generateInvalidUrl();
          
          // Attempt to add server with invalid URL
          final invalidResult = await repository.addServer(invalidUrl, faker.company.name());
          
          // Property 2: Invalid URLs should be rejected with ValidationFailure
          expect(
            invalidResult.isLeft(),
            isTrue,
            reason: 'Iteration $i: Invalid URL should be rejected\nURL: $invalidUrl',
          );
          
          // Verify the failure is a ValidationFailure
          invalidResult.fold(
            (failure) {
              expect(
                failure.runtimeType.toString(),
                equals('ValidationFailure'),
                reason: 'Iteration $i: Should return ValidationFailure for invalid URL\nURL: $invalidUrl',
              );
              expect(
                failure.message.toLowerCase(),
                contains('url'),
                reason: 'Iteration $i: Error message should mention URL\nURL: $invalidUrl',
              );
            },
            (_) => fail('Should not succeed with invalid URL'),
          );
        }
      },
    );

    // Property: Valid HTTP URLs should be accepted
    test(
      'for any valid HTTP URL, '
      'validation should accept the URL',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate HTTP URLs with various formats
          final httpUrls = [
            'http://${faker.internet.domainName()}',
            'http://${faker.internet.ipv4Address()}',
            'http://localhost',
            'http://${faker.internet.domainName()}:${faker.randomGenerator.integer(65535, min: 1024)}',
            'http://${faker.internet.ipv4Address()}:9090',
            'http://localhost:9090',
            'http://${faker.internet.domainName()}/api/v1',
          ];
          
          final url = httpUrls[random.nextInt(httpUrls.length)];
          
          when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});
          when(mockApiClient.checkHealth(any)).thenAnswer(
            (_) async => const Right(true),
          );
          
          final result = await repository.addServer(url, faker.company.name());
          
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: HTTP URL should be accepted\nURL: $url',
          );
        }
      },
    );

    // Property: Valid HTTPS URLs should be accepted
    test(
      'for any valid HTTPS URL, '
      'validation should accept the URL',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate HTTPS URLs with various formats
          final httpsUrls = [
            'https://${faker.internet.domainName()}',
            'https://${faker.internet.ipv4Address()}',
            'https://localhost',
            'https://${faker.internet.domainName()}:${faker.randomGenerator.integer(65535, min: 1024)}',
            'https://${faker.internet.ipv4Address()}:9090',
            'https://localhost:9090',
            'https://${faker.internet.domainName()}/api/v1',
          ];
          
          final url = httpsUrls[random.nextInt(httpsUrls.length)];
          
          when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});
          when(mockApiClient.checkHealth(any)).thenAnswer(
            (_) async => const Right(true),
          );
          
          final result = await repository.addServer(url, faker.company.name());
          
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: HTTPS URL should be accepted\nURL: $url',
          );
        }
      },
    );

    // Property: URLs without HTTP/HTTPS scheme should be rejected
    test(
      'for any URL without http:// or https:// scheme, '
      'validation should reject the URL',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate URLs without proper scheme
          final invalidSchemeUrls = [
            faker.internet.domainName(),
            '${faker.internet.ipv4Address()}:9090',
            'localhost:9090',
            'ftp://${faker.internet.domainName()}',
            'ws://${faker.internet.domainName()}',
            'file:///path/to/file',
            'ssh://${faker.internet.domainName()}',
          ];
          
          final url = invalidSchemeUrls[random.nextInt(invalidSchemeUrls.length)];
          
          final result = await repository.addServer(url, faker.company.name());
          
          expect(
            result.isLeft(),
            isTrue,
            reason: 'Iteration $i: URL without HTTP/HTTPS scheme should be rejected\nURL: $url',
          );
        }
      },
    );

    // Property: Malformed URLs should be rejected
    test(
      'for any malformed URL string, '
      'validation should reject the URL',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate malformed URLs (empty authority)
          final malformedUrls = [
            'http://',
            'https://',
            'http:/',
            'http:',
            '://${faker.internet.domainName()}',
            'http///${faker.internet.domainName()}',
            'http:///path',
            'https:///path',
          ];
          
          final url = malformedUrls[random.nextInt(malformedUrls.length)];
          
          final result = await repository.addServer(url, faker.company.name());
          
          expect(
            result.isLeft(),
            isTrue,
            reason: 'Iteration $i: Malformed URL should be rejected\nURL: $url',
          );
        }
      },
    );

    // Property: Empty or whitespace-only strings should be rejected
    test(
      'for any empty or whitespace-only string, '
      'validation should reject the URL',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate empty or whitespace strings
          final emptyUrls = [
            '',
            ' ',
            '  ',
            '   ',
            '\t',
            '\n',
            '\r',
            ' \t\n ',
          ];
          
          final url = emptyUrls[random.nextInt(emptyUrls.length)];
          
          final result = await repository.addServer(url, faker.company.name());
          
          expect(
            result.isLeft(),
            isTrue,
            reason: 'Iteration $i: Empty or whitespace URL should be rejected\nURL: "$url"',
          );
        }
      },
    );

    // Property: URLs with spaces should be rejected
    test(
      'for any URL containing spaces, '
      'validation should reject the URL',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate URLs with spaces
          final urlsWithSpaces = [
            'http://${faker.internet.domainName()} with spaces',
            'http:// ${faker.internet.domainName()}',
            'http://${faker.internet.domainName()} ',
            ' http://${faker.internet.domainName()}',
            'http://my server.com',
            'https://server name.com',
          ];
          
          final url = urlsWithSpaces[random.nextInt(urlsWithSpaces.length)];
          
          final result = await repository.addServer(url, faker.company.name());
          
          expect(
            result.isLeft(),
            isTrue,
            reason: 'Iteration $i: URL with spaces should be rejected\nURL: "$url"',
          );
        }
      },
    );

    // Property: URLs with ports should be accepted if otherwise valid
    test(
      'for any valid URL with a port number, '
      'validation should accept the URL',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate random port
          final port = faker.randomGenerator.integer(65535, min: 1024);
          
          // Generate URLs with ports
          final urlsWithPorts = [
            'http://${faker.internet.domainName()}:$port',
            'https://${faker.internet.domainName()}:$port',
            'http://${faker.internet.ipv4Address()}:$port',
            'https://${faker.internet.ipv4Address()}:$port',
            'http://localhost:$port',
            'https://localhost:$port',
          ];
          
          final url = urlsWithPorts[random.nextInt(urlsWithPorts.length)];
          
          when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});
          when(mockApiClient.checkHealth(any)).thenAnswer(
            (_) async => const Right(true),
          );
          
          final result = await repository.addServer(url, faker.company.name());
          
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: URL with port should be accepted\nURL: $url',
          );
        }
      },
    );

    // Property: URLs with paths should be accepted if otherwise valid
    test(
      'for any valid URL with a path component, '
      'validation should accept the URL',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate URLs with paths
          final urlsWithPaths = [
            'http://${faker.internet.domainName()}/api',
            'https://${faker.internet.domainName()}/api/v1',
            'http://${faker.internet.domainName()}/path/to/resource',
            'https://${faker.internet.ipv4Address()}/prometheus',
            'http://localhost:9090/api/v1/query',
          ];
          
          final url = urlsWithPaths[random.nextInt(urlsWithPaths.length)];
          
          when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});
          when(mockApiClient.checkHealth(any)).thenAnswer(
            (_) async => const Right(true),
          );
          
          final result = await repository.addServer(url, faker.company.name());
          
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: URL with path should be accepted\nURL: $url',
          );
        }
      },
    );

    // Property: Validation should be consistent (same input produces same result)
    test(
      'for any URL string, '
      'validating the same URL multiple times should produce consistent results',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate a URL (could be valid or invalid)
          final url = random.nextBool() ? generateValidUrl() : generateInvalidUrl();
          
          when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});
          when(mockApiClient.checkHealth(any)).thenAnswer(
            (_) async => const Right(true),
          );
          
          // Validate the same URL three times
          final result1 = await repository.addServer(url, faker.company.name());
          final result2 = await repository.addServer(url, faker.company.name());
          final result3 = await repository.addServer(url, faker.company.name());
          
          // All results should be consistent (all success or all failure)
          expect(
            result1.isRight(),
            equals(result2.isRight()),
            reason: 'Iteration $i: Validation should be consistent (result1 vs result2)\nURL: $url',
          );
          
          expect(
            result2.isRight(),
            equals(result3.isRight()),
            reason: 'Iteration $i: Validation should be consistent (result2 vs result3)\nURL: $url',
          );
        }
      },
    );

    // Property: checkServerAvailability should also validate URL
    test(
      'for any URL string, '
      'checkServerAvailability should validate the URL before checking availability',
      () async {
        for (int i = 0; i < 100; i++) {
          // Test with invalid URL
          final invalidUrl = generateInvalidUrl();
          
          final result = await repository.checkServerAvailability(invalidUrl);
          
          // Should return ValidationFailure without calling API
          expect(
            result.isLeft(),
            isTrue,
            reason: 'Iteration $i: checkServerAvailability should reject invalid URL\nURL: $invalidUrl',
          );
          
          result.fold(
            (failure) {
              expect(
                failure.runtimeType.toString(),
                equals('ValidationFailure'),
                reason: 'Iteration $i: Should return ValidationFailure\nURL: $invalidUrl',
              );
            },
            (_) => fail('Should not succeed with invalid URL'),
          );
          
          // Verify API client was not called
          verifyNever(mockApiClient.checkHealth(invalidUrl));
        }
      },
    );

    // Property: updateServer should also validate URL
    test(
      'for any server with invalid URL, '
      'updateServer should reject the update with ValidationFailure',
      () async {
        for (int i = 0; i < 100; i++) {
          // Create a server with invalid URL
          final invalidUrl = generateInvalidUrl();
          
          // Create a mock server entity
          final server = PrometheusServer(
            id: faker.guid.guid(),
            url: invalidUrl,
            name: faker.company.name(),
            isAvailable: false,
            lastChecked: null,
          );
          
          final result = await repository.updateServer(server);
          
          // Should return ValidationFailure
          expect(
            result.isLeft(),
            isTrue,
            reason: 'Iteration $i: updateServer should reject invalid URL\nURL: $invalidUrl',
          );
          
          result.fold(
            (failure) {
              expect(
                failure.runtimeType.toString(),
                equals('ValidationFailure'),
                reason: 'Iteration $i: Should return ValidationFailure\nURL: $invalidUrl',
              );
            },
            (_) => fail('Should not succeed with invalid URL'),
          );
          
          // Verify storage was not called
          verifyNever(mockStorageService.saveServer(any));
        }
      },
    );

    // Property: Case sensitivity - scheme should be case-insensitive
    test(
      'for any URL with different case schemes (HTTP, Http, http), '
      'validation should handle them correctly',
      () async {
        for (int i = 0; i < 100; i++) {
          final domain = faker.internet.domainName();
          
          // Test various case combinations
          final urls = [
            'http://$domain',
            'HTTP://$domain',
            'Http://$domain',
            'https://$domain',
            'HTTPS://$domain',
            'Https://$domain',
          ];
          
          for (final url in urls) {
            when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});
            when(mockApiClient.checkHealth(any)).thenAnswer(
              (_) async => const Right(true),
            );
            
            final result = await repository.addServer(url, faker.company.name());
            
            // URI parsing in Dart handles case-insensitive schemes
            // So these should all be accepted
            expect(
              result.isRight(),
              isTrue,
              reason: 'Iteration $i: URL with case-variant scheme should be accepted\nURL: $url',
            );
          }
        }
      },
    );

    // Property: Special characters in domain should be handled correctly
    test(
      'for any URL with special characters in domain, '
      'validation should handle them according to URL standards',
      () async {
        for (int i = 0; i < 100; i++) {
          // Valid special characters in domain
          final validDomains = [
            'http://my-server.com',
            'http://my_server.com',
            'http://server123.example.com',
            'http://sub.domain.example.com',
            'https://api-v2.example.com',
          ];
          
          final url = validDomains[random.nextInt(validDomains.length)];
          
          when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});
          when(mockApiClient.checkHealth(any)).thenAnswer(
            (_) async => const Right(true),
          );
          
          final result = await repository.addServer(url, faker.company.name());
          
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: URL with valid special characters should be accepted\nURL: $url',
          );
        }
      },
    );
  });
}
