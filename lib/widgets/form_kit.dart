import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';

/// Blue top bar with a white, rounded sheet below: the look of the
/// admission, payment, form and invoice pages.
class BluePage extends StatelessWidget {
  const BluePage({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.bottom,
  });
  final String title;
  final Widget child;
  final List<Widget>? actions;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top + kToolbarHeight;
    return Scaffold(
      backgroundColor: AppColors.primary,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: Colors.white,
        titleTextStyle: Theme.of(context)
            .appBarTheme
            .titleTextStyle
            ?.copyWith(color: Colors.white),
        centerTitle: true,
        title: Text(title),
        actions: actions,
      ),
      body: Stack(children: [
        // Soft lighter circle in the blue band, top right.
        Positioned(
          right: -70,
          top: -110,
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.09),
            ),
          ),
        ),
        Positioned.fill(
          top: top + 6,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            child: Column(children: [
              Expanded(child: child),
              if (bottom != null) bottom!,
            ]),
          ),
        ),
      ]),
    );
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
              color: const Color(0xFFEFF2F7),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: AppColors.primary, size: 30),
        ),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1B2230))),
            const SizedBox(height: 4),
            Text(subtitle,
                style: const TextStyle(
                    color: AppColors.textSecondary, height: 1.4)),
          ]),
        ),
      ]);
}

/// White box with a thin border that groups the fields.
class FieldBox extends StatelessWidget {
  const FieldBox({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE6EAF0)),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 7),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF3A4350))),
      );
}

InputDecoration kitDecoration(IconData icon, String hint,
        {bool enabled = true}) =>
    InputDecoration(
      prefixIcon: Icon(icon, color: const Color(0xFF5B6472), size: 22),
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFA0AAB8), fontSize: 14.5),
      filled: true,
      fillColor: enabled ? Colors.white : const Color(0xFFEEF1F5),
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 17),
      border: _b(const Color(0xFFE1E6EE)),
      enabledBorder: _b(const Color(0xFFE1E6EE)),
      disabledBorder: _b(const Color(0xFFE1E6EE)),
      focusedBorder: _b(AppColors.primary, 1.6),
    );

OutlineInputBorder _b(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c, width: w));

class KitText extends StatelessWidget {
  const KitText({
    super.key,
    required this.controller,
    required this.icon,
    required this.hint,
    this.validator,
    this.digits = false,
    this.maxLength = 80,
    this.keyboard,
    this.maxLines = 1,
  });
  final TextEditingController controller;
  final IconData icon;
  final String hint;
  final FormFieldValidator<String>? validator;
  final bool digits;
  final int maxLength;
  final TextInputType? keyboard;
  final int maxLines;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        maxLength: maxLength,
        maxLines: maxLines,
        minLines: 1,
        keyboardType:
            keyboard ?? (digits ? TextInputType.number : TextInputType.text),
        inputFormatters:
            digits ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: kitDecoration(icon, hint),
        validator: validator,
      );
}

class KitDropdown<T> extends StatelessWidget {
  const KitDropdown({
    super.key,
    required this.icon,
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
    this.enabled = true,
  });
  final IconData icon;
  final String hint;
  final T? value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;
  final FormFieldValidator<T>? validator;
  final bool enabled;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
        value: value,
        isExpanded: true,
        menuMaxHeight: 380,
        borderRadius: BorderRadius.circular(12),
        icon: const Icon(Icons.keyboard_arrow_down_rounded),
        decoration: kitDecoration(icon, hint, enabled: enabled),
        hint: Text(hint,
            style: const TextStyle(color: Color(0xFFA0AAB8), fontSize: 14.5)),
        validator: validator,
        items: [
          for (final (v, label) in items)
            DropdownMenuItem<T>(
                value: v, child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: enabled ? onChanged : null,
      );
}

/// Wide blue gradient button.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  });
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onPressed == null && !busy ? 0.5 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
                colors: [Color(0xFF1565C0), Color(0xFF29A3E3)]),
            boxShadow: [
              BoxShadow(
                  color: const Color(0xFF1565C0).withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4)),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: busy ? null : onPressed,
              child: SizedBox(
                height: 56,
                child: Center(
                  child: busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4, color: Colors.white))
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          if (icon != null) ...[
                            Icon(icon, color: Colors.white, size: 21),
                            const SizedBox(width: 8),
                          ],
                          Text(label,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700)),
                        ]),
                ),
              ),
            ),
          ),
        ),
      );
}

String? requiredField(String? v, String msg) =>
    v == null || v.trim().isEmpty ? msg : null;

final mobileRe = RegExp(r'^01[3-9]\d{8}$');
