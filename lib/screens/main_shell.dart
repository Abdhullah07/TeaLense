import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:tealense/models/batch_result.dart';
import 'package:tealense/models/scan_models.dart';
import 'package:tealense/screens/analyzing_tab.dart';
import 'package:tealense/screens/batch_details_tab.dart';
import 'package:tealense/screens/batch_result_screen.dart';
import 'package:tealense/screens/confirm_tab.dart';
import 'package:tealense/screens/history_tab.dart';
import 'package:tealense/screens/home_tab.dart';
import 'package:tealense/screens/reports_tab.dart';
import 'package:tealense/screens/scan_tab.dart';
import 'package:tealense/screens/suppliers_tab.dart';
import 'package:tealense/services/grade_classifier.dart';
import 'package:tealense/state/scan_session.dart';
import 'package:tealense/state/shell_controller.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/widgets/app_bottom_bar.dart';

/// Holds the bottom navigation bar and the main screens.
/// Pages: 0 = Home, 1 = Suppliers, 2 = Reports, 3 = History, 4 = Scan,
/// 5 = Preview & Confirm (after a photo is captured or picked),
/// 6 = Analyzing (after Analyze is tapped),
/// 7 = Batch Details (supplier name and batch number, before scanning).
/// The centre camera button starts a new batch at the Batch Details screen.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _scanIndex = 4;
  static const _confirmIndex = 5;
  static const _analyzingIndex = 6;
  static const _detailsIndex = 7;
  int _index = 0;

  /// Changes for every new batch so the Batch Details fields start empty.
  int _detailsRun = 0;

  bool get _inScanFlow => const [4, 5, 6, 7].contains(_index);

  /// The photo waiting on the Preview & Confirm screen.
  XFile? _photo;

  @override
  void initState() {
    super.initState();
    ShellController.instance.addListener(_onNavRequest);
  }

  @override
  void dispose() {
    ShellController.instance.removeListener(_onNavRequest);
    super.dispose();
  }

  /// Another screen asked for a tab (for example after saving a result).
  void _onNavRequest() {
    final tab = ShellController.instance.requested;
    if (tab == null || !mounted) return;
    if (tab == _detailsIndex) {
      _startNewBatch();
      return;
    }
    setState(() {
      _index = tab;
      _photo = null;
    });
  }

  void _select(int i) => setState(() => _index = i);

  /// Scan Leaves / the camera button: start a new batch at Batch Details.
  void _startNewBatch() {
    ScanSession.instance.clear();
    setState(() {
      _detailsRun++;
      _photo = null;
      _index = _detailsIndex;
    });
  }

  void _onPhoto(XFile photo) => setState(() {
    _photo = photo;
    _index = _confirmIndex;
  });

  void _retake() => setState(() {
    _photo = null;
    _index = _scanIndex;
  });

  void _analyze() => setState(() => _index = _analyzingIndex);

  /// The model has graded the photo: show the result.
  Future<void> _onPrediction(GradePrediction prediction) async {
    final photo = _photo;
    await openBatchResult(
      context,
      BatchResult.fromPrediction(
        number: ScanDefaults.batchNumber,
        supplier: ScanDefaults.supplier,
        location: ScanDefaults.location,
        weightKg: ScanDefaults.weightKg,
        prediction: prediction,
        photoPath: photo?.path,
      ),
      isNew: true,
    );
    if (!mounted) return;
    // Back from the result without saving: clear the photo and return to
    // Home. (If the result was saved, the shell was already sent to Home.)
    if (_index == _analyzingIndex) {
      setState(() {
        _photo = null;
        _index = 0;
      });
    }
  }

  /// The photo could not be graded: go back to the preview with a message.
  void _onAnalysisError(String message) {
    if (!mounted) return;
    setState(() => _index = _confirmIndex);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dashboardBg,
      body: IndexedStack(
        index: _index,
        children: [
          HomeTab(
            onScan: _startNewBatch,
            onSuppliers: () => _select(1),
            onReports: () => _select(2),
          ),
          const SuppliersTab(),
          const ReportsTab(),
          const HistoryTab(),
          ScanTab(
            onBack: () => _select(_detailsIndex),
            onPhoto: _onPhoto,
            active: _index == _scanIndex,
          ),
          ConfirmTab(photo: _photo, onRetake: _retake, onAnalyze: _analyze),
          AnalyzingTab(
            active: _index == _analyzingIndex,
            photoPath: _photo?.path,
            onResult: _onPrediction,
            onError: _onAnalysisError,
          ),
          BatchDetailsTab(
            key: ValueKey(_detailsRun),
            onBack: () => _select(0),
            onContinue: () => _select(_scanIndex),
          ),
        ],
      ),
      // Hidden while typing so it doesn't ride up above the keyboard.
      bottomNavigationBar: MediaQuery.of(context).viewInsets.bottom > 0
          ? null
          : AppBottomBar(
        currentIndex: _index,
        onSelect: _select,
        onScan: () {
          if (!_inScanFlow) _startNewBatch();
        },
        scanActive: _inScanFlow,
      ),
    );
  }
}