import 'package:flutter/foundation.dart';

/// Lets any screen ask the main shell to switch tab.
/// Tabs: 0 Home, 1 Suppliers, 2 Reports, 3 History, 4 Scan,
/// 7 = start a new batch (Batch Details).
class ShellController extends ChangeNotifier {
  ShellController._();

  static final ShellController instance = ShellController._();

  int? requested;

  void goTo(int tab) {
    requested = tab;
    notifyListeners();
  }
}