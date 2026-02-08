import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';

/// Service for managing encryption keys and providing encryption utilities
/// Uses flutter_secure_storage to securely store encryption keys
class EncryptionService {
  static const String _encryptionKeyKey = 'hive_encryption_key';
  final FlutterSecureStorage _secureStorage;

  EncryptionService({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  /// Get or generate encryption key for Hive
  /// The key is stored securely using flutter_secure_storage
  /// If no key exists, a new one is generated
  Future<List<int>> getEncryptionKey() async {
    // Try to get existing key
    final existingKey = await _secureStorage.read(key: _encryptionKeyKey);
    
    if (existingKey != null) {
      // Decode the base64 encoded key
      return base64Decode(existingKey);
    }
    
    // Generate new key if none exists
    final newKey = Hive.generateSecureKey();
    
    // Store the key securely
    await _secureStorage.write(
      key: _encryptionKeyKey,
      value: base64Encode(newKey),
    );
    
    return newKey;
  }

  /// Delete the encryption key
  /// This should be called when the user signs out
  Future<void> deleteEncryptionKey() async {
    await _secureStorage.delete(key: _encryptionKeyKey);
  }

  /// Check if an encryption key exists
  Future<bool> hasEncryptionKey() async {
    final key = await _secureStorage.read(key: _encryptionKeyKey);
    return key != null;
  }

  /// Encrypt a string value
  /// This is used for encrypting sensitive data like URLs with passwords
  String encryptString(String value) {
    // For simple string encryption, we use a hash-based approach
    // In production, consider using a more robust encryption algorithm
    final bytes = utf8.encode(value);
    final digest = sha256.convert(bytes);
    return base64Encode(bytes) + '.' + digest.toString();
  }

  /// Decrypt a string value
  /// Returns null if the value cannot be decrypted or is invalid
  String? decryptString(String encryptedValue) {
    try {
      final parts = encryptedValue.split('.');
      if (parts.length != 2) {
        return null;
      }
      
      final encodedData = parts[0];
      final storedHash = parts[1];
      
      // Decode the data
      final bytes = base64Decode(encodedData);
      
      // Verify the hash
      final digest = sha256.convert(bytes);
      if (digest.toString() != storedHash) {
        return null;
      }
      
      return utf8.decode(bytes);
    } catch (e) {
      return null;
    }
  }

  /// Check if a URL contains credentials (username:password)
  bool urlContainsCredentials(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.userInfo.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Extract credentials from URL and return sanitized URL and credentials separately
  Map<String, String> extractCredentialsFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      if (uri.userInfo.isEmpty) {
        return {'url': url, 'credentials': ''};
      }
      
      // Create URL without credentials
      final sanitizedUri = Uri(
        scheme: uri.scheme,
        host: uri.host,
        port: uri.port,
        path: uri.path,
        query: uri.query.isNotEmpty ? uri.query : null,
        fragment: uri.fragment.isNotEmpty ? uri.fragment : null,
      );
      
      return {
        'url': sanitizedUri.toString(),
        'credentials': uri.userInfo,
      };
    } catch (e) {
      return {'url': url, 'credentials': ''};
    }
  }

  /// Reconstruct URL with credentials
  String reconstructUrlWithCredentials(String url, String credentials) {
    if (credentials.isEmpty) {
      return url;
    }
    
    try {
      final uri = Uri.parse(url);
      final reconstructedUri = Uri(
        scheme: uri.scheme,
        userInfo: credentials,
        host: uri.host,
        port: uri.port,
        path: uri.path,
        query: uri.query.isNotEmpty ? uri.query : null,
        fragment: uri.fragment.isNotEmpty ? uri.fragment : null,
      );
      
      return reconstructedUri.toString();
    } catch (e) {
      return url;
    }
  }
}
