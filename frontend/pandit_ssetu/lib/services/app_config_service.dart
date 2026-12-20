import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import '../config/api_config.dart';
import '../models/app_ui_config.dart';
import 'api_service.dart';

class AppConfigService extends ChangeNotifier with WidgetsBindingObserver {
  static final AppConfigService _instance = AppConfigService._internal();
  factory AppConfigService() => _instance;
  AppConfigService._internal();

  static const String _storageKey = 'sarv_cached_app_ui_config';
  static const int _maxSupportedSchemaVersion = 1;

  AppUiConfig _config = const AppUiConfig();
  int _version = 1;
  String? _id;
  DateTime? _publishedAt;
  bool _isLoading = false;
  DateTime? _lastFetchedAt;
  Timer? _pollingTimer;
  socket_io.Socket? _socket;
  bool _isObserverRegistered = false;

  AppUiConfig get config => _config;
  AppUiThemeConfig get theme => _config.theme;
  int get version => _version;
  String? get id => _id;
  DateTime? get publishedAt => _publishedAt;
  bool get isLoading => _isLoading;
  DateTime? get lastFetchedAt => _lastFetchedAt;

  /// Returns sections sorted by `order`, filtered by `enabled`
  List<AppSectionConfig> get enabledSections {
    final list = _config.sections.where((s) => s.enabled).toList();
    list.sort((a, b) => a.order.compareTo(b.order));
    return list;
  }

  /// Initialize: register lifecycle observer, load cached config, fetch fresh, and connect realtime updates
  Future<void> initialize({bool enableSocket = true, bool enablePolling = true}) async {
    if (!_isObserverRegistered) {
      WidgetsBinding.instance.addObserver(this);
      _isObserverRegistered = true;
    }

    await loadFromCache();
    await fetchRemoteConfig();

    if (enableSocket) {
      await startRealtimeUpdates();
    }
    if (enablePolling) {
      _startPeriodicPolling();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Re-check remote config when user returns to app if > 30s elapsed
      final last = _lastFetchedAt;
      if (last == null || DateTime.now().difference(last) > const Duration(seconds: 30)) {
        debugPrint('AppConfigService: App resumed from background, checking for layout updates...');
        fetchRemoteConfig();
      }
    }
  }

  /// Load cached configuration from SharedPreferences for instant zero-latency UI
  Future<void> loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedStr = prefs.getString(_storageKey);
      if (cachedStr != null && cachedStr.isNotEmpty) {
        final decoded = jsonDecode(cachedStr) as Map<String, dynamic>;

        // Handle both wrapped payload format and raw config format
        if (decoded.containsKey('config') && decoded['config'] is Map<String, dynamic>) {
          _version = (decoded['version'] is num) ? (decoded['version'] as num).toInt() : 1;
          _id = decoded['id']?.toString();
          if (decoded['publishedAt'] != null) {
            _publishedAt = DateTime.tryParse(decoded['publishedAt'].toString());
          }
          _config = AppUiConfig.fromJson(decoded['config'] as Map<String, dynamic>);
        } else {
          _config = AppUiConfig.fromJson(decoded);
        }

        notifyListeners();
      }
    } catch (e) {
      debugPrint('AppConfigService: Failed to load from cache: $e');
    }
  }

  /// Fetch active configuration from remote backend endpoint (/api/v1/app-config)
  Future<bool> fetchRemoteConfig({http.Client? client, bool force = false}) async {
    _isLoading = true;
    final httpClient = client ?? http.Client();

    try {
      final uri = Uri.parse('${ApiService.baseUrl}/app-config');
      final response = await httpClient.get(uri).timeout(
        const Duration(seconds: 6),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['success'] == true && body['data'] != null) {
          final data = body['data'] as Map<String, dynamic>;
          final configJson = data['config'] as Map<String, dynamic>?;
          final remoteVersion = (data['version'] is num) ? (data['version'] as num).toInt() : 1;

          if (configJson != null) {
            final remoteSchemaVersion = (configJson['schemaVersion'] is num)
                ? (configJson['schemaVersion'] as num).toInt()
                : 1;

            // Safe schema evolution guard
            if (remoteSchemaVersion > _maxSupportedSchemaVersion) {
              debugPrint('AppConfigService: Schema v$remoteSchemaVersion unsupported by this client build; retaining existing layout.');
              return false;
            }

            final parsedConfig = AppUiConfig.fromJson(configJson);
            final hasVersionChanged = remoteVersion != _version;

            _config = parsedConfig;
            _version = remoteVersion;
            _id = data['id']?.toString();
            if (data['publishedAt'] != null) {
              _publishedAt = DateTime.tryParse(data['publishedAt'].toString());
            }
            _lastFetchedAt = DateTime.now();

            // Persist full wrapper to SharedPreferences
            try {
              final prefs = await SharedPreferences.getInstance();
              final cachePayload = {
                'id': _id,
                'version': _version,
                'publishedAt': _publishedAt?.toIso8601String(),
                'config': configJson,
              };
              await prefs.setString(_storageKey, jsonEncode(cachePayload));
            } catch (_) {}

            if (hasVersionChanged || force) {
              debugPrint('AppConfigService: Live layout updated to Version $_version');
            }

            notifyListeners();
            return true;
          }
        }
      }
    } catch (e) {
      debugPrint('AppConfigService: Remote config fetch failed (using fallback/cache): $e');
    } finally {
      _isLoading = false;
      if (client == null) {
        httpClient.close();
      }
    }
    return false;
  }

  /// Connect to backend Socket.IO for instantaneous (<100ms) live updates upon publish
  Future<void> startRealtimeUpdates({socket_io.Socket? socket}) async {
    if (socket != null) {
      _socket = socket;
    } else {
      if (_socket != null && _socket!.connected) return;

      try {
        final token = await ApiService.getToken();
        final authPayload = <String, dynamic>{
          if (token != null && token.isNotEmpty) 'token': token else 'guest': true,
        };

        _socket?.dispose();
        _socket = socket_io.io(
          ApiConfig.socketUrl,
          socket_io.OptionBuilder()
              .setTransports(['websocket'])
              .setAuth(authPayload)
              .enableAutoConnect()
              .enableReconnection()
              .build(),
        );
      } catch (e) {
        debugPrint('AppConfigService: Realtime socket initialization skipped: $e');
        return;
      }
    }

    _socket?.on('app_config:published', (data) {
      debugPrint('AppConfigService: Received real-time live update notification from server: $data');
      if (data is Map) {
        final incomingVersion = (data['version'] is num) ? (data['version'] as num).toInt() : null;
        if (incomingVersion != null && incomingVersion <= _version) {
          debugPrint('AppConfigService: Received version $incomingVersion <= current $_version, skipping redundant fetch');
          return;
        }
      }
      fetchRemoteConfig(force: true);
    });
  }

  void stopRealtimeUpdates() {
    _socket?.off('app_config:published');
    _socket?.dispose();
    _socket = null;
  }

  /// Periodic background polling (every 5 mins) as a resilient safety net
  void _startPeriodicPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      fetchRemoteConfig();
    });
  }

  /// Reset to safe default configuration
  void resetToDefaults() {
    _config = const AppUiConfig();
    _version = 1;
    _id = null;
    _publishedAt = null;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_isObserverRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _isObserverRegistered = false;
    }
    _pollingTimer?.cancel();
    stopRealtimeUpdates();
    super.dispose();
  }
}

final appConfigService = AppConfigService();
