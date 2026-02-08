import 'package:hive_flutter/hive_flutter.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';
import 'package:prometheus_mobile_monitor/core/security/encryption_service.dart';

/// Service for initializing and managing Hive boxes
class HiveService {
  static const String serversBox = 'servers';
  static const String hostsBox = 'hosts';
  static const String settingsBox = 'settings';
  static const String metricsCacheBox = 'metrics_cache';
  static const String secureSettingsBox = 'secure_settings';

  static EncryptionService? _encryptionService;
  static List<int>? _encryptionKey;

  /// Initialize Hive and open all required boxes
  /// If encryptionService is provided, sensitive boxes will be encrypted
  static Future<void> init({EncryptionService? encryptionService}) async {
    await Hive.initFlutter();
    
    _encryptionService = encryptionService;
    
    // Get encryption key if encryption service is provided
    if (_encryptionService != null) {
      _encryptionKey = await _encryptionService!.getEncryptionKey();
    }
    
    // Register TypeAdapters
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(PrometheusServerModelAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(HostModelAdapter());
    }
    
    // Open non-encrypted boxes
    await Hive.openBox(serversBox);
    await Hive.openBox(hostsBox);
    await Hive.openBox(metricsCacheBox);
    
    // Open settings box (may contain sensitive data, so encrypt if key available)
    if (_encryptionKey != null) {
      await Hive.openBox(settingsBox, encryptionCipher: HiveAesCipher(_encryptionKey!));
      // Open secure settings box for authentication tokens
      await Hive.openBox(secureSettingsBox, encryptionCipher: HiveAesCipher(_encryptionKey!));
    } else {
      await Hive.openBox(settingsBox);
      await Hive.openBox(secureSettingsBox);
    }
  }

  /// Get a specific box by name
  static Box getBox(String boxName) {
    return Hive.box(boxName);
  }

  /// Close all boxes
  static Future<void> closeAll() async {
    await Hive.close();
  }

  /// Clear all data from all boxes
  static Future<void> clearAll() async {
    await Hive.box(serversBox).clear();
    await Hive.box(hostsBox).clear();
    await Hive.box(settingsBox).clear();
    await Hive.box(metricsCacheBox).clear();
    if (Hive.isBoxOpen(secureSettingsBox)) {
      await Hive.box(secureSettingsBox).clear();
    }
  }
  
  /// Delete all boxes and encryption key
  /// This should be called when the user signs out
  static Future<void> deleteAll() async {
    await closeAll();
    await Hive.deleteBoxFromDisk(serversBox);
    await Hive.deleteBoxFromDisk(hostsBox);
    await Hive.deleteBoxFromDisk(settingsBox);
    await Hive.deleteBoxFromDisk(metricsCacheBox);
    await Hive.deleteBoxFromDisk(secureSettingsBox);
    
    // Delete encryption key
    if (_encryptionService != null) {
      await _encryptionService!.deleteEncryptionKey();
    }
  }
}

