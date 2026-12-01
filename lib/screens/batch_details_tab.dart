import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/models/supplier_models.dart';
import 'package:tealense/state/scan_session.dart';
import 'package:tealense/theme/app_colors.dart';
import 'package:tealense/widgets/app_top_bar.dart';
import 'package:tealense/widgets/supplier_sheets.dart';

/// Asks for the supplier, batch number, weight and location before scanning.
/// The supplier is picked from the saved supplier list.
class BatchDetailsTab extends StatefulWidget {
  const BatchDetailsTab({
    super.key,
    required this.onBack,
    required this.onContinue,
  });

  /// Back arrow: returns to Home.
  final VoidCallback onBack;

  /// "Continue to Scan": opens the camera screen.
  final VoidCallback onContinue;

  @override
  State<BatchDetailsTab> createState() => _BatchDetailsTabState();
}

class _BatchDetailsTabState extends State<BatchDetailsTab> {
  final _formKey = GlobalKey<FormState>();
  final _batch = TextEditingController();
  final _weight = TextEditingController();
  final _location = TextEditingController();
  Supplier? _supplier;

  @override
  void dispose() {
    _batch.dispose();
    _weight.dispose();
    _location.dispose();
    super.dispose();
  }

  void _continue() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    ScanSession.instance.set(
      supplier: _supplier!.name,
      batchNumber: int.parse(_batch.text.trim()),
      weightKg: int.parse(_weight.text.trim()),
      location: _location.text.trim(),
    );
    widget.onContinue();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.dashboardBg,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(onBack: widget.onBack),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _FieldLabel('Name of Supplier'),
                    const SizedBox(height: 10),
                    FormField<Supplier>(
                      validator: (_) =>
                      _supplier == null ? 'Select a supplier' : null,
                      builder: (state) => InkWell(
                        borderRadius: BorderRadius.circular(30),
                        onTap: () async {
                          final picked = await showSupplierPickerSheet(
                            context,
                            selectedId: _supplier?.id,
                          );
                          if (picked == null) return;
                          setState(() {
                            _supplier = picked;
                            // Fill in the supplier's location. It can still
                            // be changed for this batch.
                            _location.text = picked.location;
                          });
                          state.didChange(picked);
                        },
                        child: InputDecorator(
                          isEmpty: _supplier == null,
                          decoration: _decoration(
                            hint: 'Select supplier',
                            icon: Icons.person_outline,
                          ).copyWith(
                            errorText: state.errorText,
                            suffixIcon: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: AppColors.muted,
                            ),
                          ),
                          child: Text(
                            _supplier?.name ?? '',
                            style: _inputStyle(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const _FieldLabel('Batch Number'),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _batch,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                      ],
                      style: _inputStyle(),
                      decoration: _decoration(
                        hint: 'e.g. #01',
                        icon: Icons.tag_rounded,
                      ),
                      validator: (v) {
                        final value = v?.trim() ?? '';
                        if (value.isEmpty) return 'Enter the batch number';
                        if (int.parse(value) == 0) {
                          return 'Batch number must be 1 or higher';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 22),
                    const _FieldLabel('Weight (kg)'),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _weight,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                      ],
                      style: _inputStyle(),
                      decoration: _decoration(
                        hint: 'e.g. 42',
                        icon: Icons.scale_outlined,
                      ),
                      validator: (v) {
                        final value = v?.trim() ?? '';
                        if (value.isEmpty) return 'Enter the weight in kg';
                        if (int.parse(value) == 0) {
                          return 'Weight must be 1 kg or more';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 22),
                    const _FieldLabel('Location'),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _location,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _continue(),
                      style: _inputStyle(),
                      decoration: _decoration(
                        hint: 'e.g. Kandy',
                        icon: Icons.location_on_outlined,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter the location'
                          : null,
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: _continue,
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: Text(
                          'Continue to Scan',
                          style: GoogleFonts.dmSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.forest,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle _inputStyle() =>
      GoogleFonts.dmSans(fontSize: 15, color: AppColors.text);

  InputDecoration _decoration({required String hint, required IconData icon}) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.dmSans(fontSize: 15, color: AppColors.hint),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(vertical: 19),
      prefixIcon: Icon(icon, color: AppColors.muted, size: 22),
      enabledBorder: border(AppColors.divider),
      focusedBorder: border(AppColors.iconGreen, 1.5),
      errorBorder: border(AppColors.error),
      focusedErrorBorder: border(AppColors.error, 1.5),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        text,
        style: GoogleFonts.dmSans(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.header,
      padding: EdgeInsets.fromLTRB(
        18,
        MediaQuery.of(context).padding.top + 14,
        18,
        20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppTopBar(),
          const SizedBox(height: 20),
          Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.12),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onBack,
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'NEW ASSESSMENT',
                    style: GoogleFonts.dmSans(
                      color: AppColors.mint,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Batch Details',
                    style: GoogleFonts.dmSerifDisplay(
                      color: Colors.white,
                      fontSize: 26,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}