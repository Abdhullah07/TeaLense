import 'package:flutter/foundation.dart';

/// Lets another screen (for example the Suppliers screen) ask the History
/// screen to show the batches of one supplier.
class HistoryFocus extends ChangeNotifier {
  HistoryFocus._();

  static final HistoryFocus instance = HistoryFocus._();

  /// The supplier name to show. The History screen reads it and clears it.
  String? supplier;

  void show(String supplierName) {
    supplier = supplierName;
    notifyListeners();
  }
}