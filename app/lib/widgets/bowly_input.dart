import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

class BowlyInput extends StatefulWidget {
  const BowlyInput({
    this.controller,
    this.hintText,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.maxLines = 1,
    super.key,
  }) : assert(maxLines > 0);

  final TextEditingController? controller;
  final String? hintText;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  State<BowlyInput> createState() => _BowlyInputState();
}

class _BowlyInputState extends State<BowlyInput> {
  late final FocusNode _focusNode;
  bool _focused = false;

  bool get _hasError =>
      widget.errorText != null && widget.errorText!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          decoration: BoxDecoration(
            color: OB.white,
            border: Border.all(
              color: _hasError ? OB.coral : OB.black,
              width: OB.outline,
            ),
            borderRadius: BorderRadius.circular(OB.radiusInput),
            boxShadow: _focused && !_hasError
                ? [
                    const BoxShadow(
                      color: OB.sunshine,
                      offset: OB.buttonShadowOffset,
                      blurRadius: 0,
                    ),
                  ]
                : const [],
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: _focusNode,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            keyboardType: widget.keyboardType,
            maxLines: widget.maxLines,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: OB.black),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: OB.textSecondary),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
        ),
        if (_hasError) ...[
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsetsDirectional.only(top: 2),
                child: Icon(Icons.warning_rounded, color: OB.black, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.errorText!,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: OB.black),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
