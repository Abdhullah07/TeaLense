import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Tells the app whether the phone can really reach the internet.
///
/// The phone can be connected to Wi-Fi with no internet, so on top of the
/// network type this also tries to look up a Google server name. The result
/// is available as [isOnline], and listeners are told when it changes.
class ConnectivityMonitor extends ChangeNotifier {
  ConnectivityMonitor._();

  static final ConnectivityMonitor instance = ConnectivityMonitor._();

  bool _online = true;
  bool _showBackOnline = false;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _timer;
  Timer? _backOnlineTimer;

  /// False when there is no internet.
  bool get isOnline => _online;

  /// True for a few seconds right after the internet came back.
  bool get showBackOnline => _showBackOnline;

  /// Start watching. Call once when the app starts.
  Future<void> start() async {
    if (_subscription != null) return;
    _subscription = Connectivity().onConnectivityChanged.listen((_) => _check());
    // Also check now and then: the phone may lose the internet without
    // changing network type.
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _check());
    await _check();
  }

  Future<void> _check() async {
    bool online;
    try {
      final results = await Connectivity().checkConnectivity();
      final noNetwork =
          results.isEmpty || results.every((r) => r == ConnectivityResult.none);
      if (noNetwork) {
        online = false;
      } else {
        online = await _canReachInternet();
        if (!online) {
          // One more try, so a single slow moment is not shown as offline.
          await Future<void>.delayed(const Duration(seconds: 2));
          online = await _canReachInternet();
        }
      }
    } catch (e) {
      debugPrint('Connectivity check failed: $e');
      online = true; // if the check itself breaks, don't claim to be offline
    }
    _set(online);
  }

  Future<bool> _canReachInternet() async {
    try {
      final result = await InternetAddress.lookup('firestore.googleapis.com')
          .timeout(const Duration(seconds: 4));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void _set(bool online) {
    if (online == _online) return;
    final cameBack = online && !_online;
    _online = online;

    _backOnlineTimer?.cancel();
    _showBackOnline = cameBack;
    if (cameBack) {
      _backOnlineTimer = Timer(const Duration(seconds: 3), () {
        _showBackOnline = false;
        notifyListeners();
      });
    }
    notifyListeners();
  }
}