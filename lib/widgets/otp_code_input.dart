import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Champ OTP à 6 cases individuelles avec passage automatique et support copier-coller.
class OtpCodeInput extends StatefulWidget {
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onCompleted;
  final String? externalValue;

  const OtpCodeInput({
    super.key,
    required this.onChanged,
    this.onCompleted,
    this.externalValue,
  });

  @override
  State<OtpCodeInput> createState() => _OtpCodeInputState();
}

class _OtpCodeInputState extends State<OtpCodeInput> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  @override
  void didUpdateWidget(covariant OtpCodeInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.externalValue != null &&
        widget.externalValue != oldWidget.externalValue &&
        widget.externalValue!.length == 6) {
      _fillCode(widget.externalValue!);
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _fillCode(String code) {
    final digits = code.replaceAll(RegExp(r'\D'), '');
    for (int i = 0; i < 6; i++) {
      _controllers[i].text = i < digits.length ? digits[i] : '';
    }
    final combined = _controllers.map((c) => c.text).join();
    widget.onChanged(combined);
    if (combined.length == 6) {
      _focusNodes.last.unfocus();
      widget.onCompleted?.call(combined);
    }
  }

  void _onBoxChanged(int index, String value) {
    if (value.length > 1) {
      _fillCode(value);
      return;
    }

    if (value.isNotEmpty && index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }

    final combined = _controllers.map((c) => c.text).join();
    widget.onChanged(combined);
    if (combined.length == 6) {
      widget.onCompleted?.call(combined);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(6, (i) {
        return SizedBox(
          width: 48,
          height: 56,
          child: TextField(
            controller: _controllers[i],
            focusNode: _focusNodes[i],
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppTheme.primaryBlue,
            ),
            decoration: InputDecoration(
              counterText: '',
              contentPadding: EdgeInsets.zero,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppTheme.secondaryCyan, width: 2),
              ),
            ),
            onChanged: (val) => _onBoxChanged(i, val),
          ),
        );
      }),
    );
  }
}
