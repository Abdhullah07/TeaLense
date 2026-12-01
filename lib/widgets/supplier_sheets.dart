import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tealense/models/supplier_models.dart';
import 'package:tealense/state/supplier_store.dart';
import 'package:tealense/theme/app_colors.dart';

/// Bottom sheet to add a new supplier, or to edit the phone and location of
/// an existing one. Returns the saved supplier, or null if cancelled.
Future<Supplier?> showSupplierFormSheet(
    BuildContext context, {
      Supplier? existing,
    }) {
  return showModalBottomSheet<Supplier>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _SupplierFormSheet(existing: existing),
  );
}

/// Bottom sheet to pick a supplier from the saved list. It also lets the user
/// add a new supplier on the spot. Returns the chosen supplier, or null.
Future<Supplier?> showSupplierPickerSheet(
    BuildContext context, {
      String? selectedId,
    }) {
  return showModalBottomSheet<Supplier>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _SupplierPickerSheet(selectedId: selectedId),
  );
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 44,
        height: 4,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppColors.divider,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add / edit form
// ---------------------------------------------------------------------------

class _SupplierFormSheet extends StatefulWidget {
  const _SupplierFormSheet({this.existing});

  final Supplier? existing;

  @override
  State<_SupplierFormSheet> createState() => _SupplierFormSheetState();
}

class _SupplierFormSheetState extends State<_SupplierFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _phone = TextEditingController(text: widget.existing?.phone ?? '');
  late final _location =
  TextEditingController(text: widget.existing?.location ?? '');

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _location.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final store = SupplierStore.instance;
    final Supplier saved;
    if (_isEdit) {
      saved = store.update(
        widget.existing!,
        phone: _phone.text,
        location: _location.text,
      );
    } else {
      saved = store.add(
        name: _name.text,
        phone: _phone.text,
        location: _location.text,
      );
    }
    Navigator.of(context).pop(saved);
  }

  InputDecoration _decoration(String label, String hint, IconData icon) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(26),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: GoogleFonts.dmSans(color: AppColors.label),
      hintStyle: GoogleFonts.dmSans(color: AppColors.hint),
      filled: true,
      fillColor: AppColors.fieldFill,
      prefixIcon: Icon(icon, color: AppColors.muted, size: 20),
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      enabledBorder: border(AppColors.divider),
      disabledBorder: border(AppColors.divider),
      focusedBorder: border(AppColors.iconGreen, 1.5),
      errorBorder: border(AppColors.error),
      focusedErrorBorder: border(AppColors.error, 1.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.dmSans(fontSize: 15, color: AppColors.text);

    return Padding(
      // Lift the sheet above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SheetHandle(),
              Text(
                _isEdit ? 'Edit supplier' : 'Add supplier',
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 22,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isEdit
                    ? "The name can't be changed, because saved batches are "
                    'linked to it.'
                    : 'Add a supplier once, then pick them when you scan.',
                style: GoogleFonts.dmSans(fontSize: 12.5, color: AppColors.muted),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _name,
                enabled: !_isEdit,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                style: style,
                decoration: _decoration(
                  'Supplier name',
                  'e.g. Perera Estate',
                  Icons.person_outline,
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'Enter the supplier name';
                  if (!_isEdit && SupplierStore.instance.nameExists(value)) {
                    return 'This supplier is already in your list';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                style: style,
                decoration: _decoration(
                  'Phone number',
                  'e.g. +94 71 442 8810',
                  Icons.phone_outlined,
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'Enter a phone number';
                  final digits = value.replaceAll(RegExp(r'\D'), '');
                  if (digits.length < 7 || digits.length > 15) {
                    return 'Enter a valid phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _location,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                style: style,
                decoration: _decoration(
                  'Location',
                  'e.g. Kandy',
                  Icons.location_on_outlined,
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter the location'
                    : null,
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: Icon(
                    _isEdit ? Icons.check_rounded : Icons.add_rounded,
                    size: 20,
                  ),
                  label: Text(
                    _isEdit ? 'Save changes' : 'Add supplier',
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
    );
  }
}

// ---------------------------------------------------------------------------
// Picker used on the Batch Details screen
// ---------------------------------------------------------------------------

class _SupplierPickerSheet extends StatelessWidget {
  const _SupplierPickerSheet({this.selectedId});

  final String? selectedId;

  Future<void> _addNew(BuildContext context) async {
    final navigator = Navigator.of(context);
    final added = await showSupplierFormSheet(context);
    if (added != null) navigator.pop(added);
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.75;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
          child: ListenableBuilder(
            listenable: SupplierStore.instance,
            builder: (context, _) {
              final suppliers = SupplierStore.instance.suppliers;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _SheetHandle(),
                  Text(
                    'Select supplier',
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 22,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (suppliers.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'No suppliers yet. Add your first supplier below.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.dmSans(
                          fontSize: 13.5,
                          color: AppColors.muted,
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: suppliers.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: AppColors.divider),
                        itemBuilder: (context, i) => _PickerTile(
                          supplier: suppliers[i],
                          selected: suppliers[i].id == selectedId,
                          onTap: () => Navigator.of(context).pop(suppliers[i]),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: () => _addNew(context),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: Text(
                        'Add new supplier',
                        style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.accent,
                        side: BorderSide(color: AppColors.divider),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.supplier,
    required this.selected,
    required this.onTap,
  });

  final Supplier supplier;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.adapt(const Color(0xFFD9F5E2)),
                shape: BoxShape.circle,
              ),
              child: Text(
                supplier.initials,
                style: GoogleFonts.dmSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.adapt(const Color(0xFF2F6B4D)),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    supplier.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${supplier.location} · ${supplier.phone}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 22),
          ],
        ),
      ),
    );
  }
}