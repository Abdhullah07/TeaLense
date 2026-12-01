/// The supplier, batch number and weight entered on the Batch Details screen for the
/// scan that is in progress. Used by the Preview, Analyzing, Result and Save
/// screens so they show (and save) the right batch.
class ScanSession {
  ScanSession._();

  static final ScanSession instance = ScanSession._();

  String? supplier;
  int? batchNumber;
  int? weightKg;
  String? location;

  void set({
    required String supplier,
    required int batchNumber,
    required int weightKg,
    required String location,
  }) {
    this.supplier = supplier;
    this.batchNumber = batchNumber;
    this.weightKg = weightKg;
    this.location = location;
  }

  void clear() {
    supplier = null;
    batchNumber = null;
    weightKg = null;
    location = null;
  }
}