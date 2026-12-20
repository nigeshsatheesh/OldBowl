import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';
import 'bowly_button.dart';
import 'bowly_input.dart';
import 'pop_chip.dart';
import 'quantity_text.dart';
import 'sticker_card.dart';

enum UncertaintyType {
  missingQuantity,
  vagueQuantity,
  unclearStep,
  inconsistency,
  audioVideoMismatch;

  String get wireValue => switch (this) {
    UncertaintyType.missingQuantity => 'missing_quantity',
    UncertaintyType.vagueQuantity => 'vague_quantity',
    UncertaintyType.unclearStep => 'unclear_step',
    UncertaintyType.inconsistency => 'inconsistency',
    UncertaintyType.audioVideoMismatch => 'audio_video_mismatch',
  };

  static UncertaintyType fromWireValue(String value) =>
      UncertaintyType.values.firstWhere(
        (type) => type.wireValue == value,
        orElse: () => throw ArgumentError.value(
          value,
          'value',
          'Unknown UncertaintyType',
        ),
      );
}

typedef UncertaintyOptionChoice = ({String id, String label});

class UncertaintyCard extends StatefulWidget {
  const UncertaintyCard({
    required this.type,
    required this.question,
    required this.options,
    required this.amountController,
    required this.onOptionSelected,
    required this.onPlayEvidence,
    required this.onSkip,
    this.selectedOptionId,
    this.evidenceTimestampS,
    this.evidenceSnippet,
    this.disabledEvidenceNote,
    this.headerLabel,
    this.evidencePlaying = false,
    this.frameThumbnail,
    this.initialUnit = QuantityUnit.cup,
    this.onUnitChanged,
    this.onCustomAmountChanged,
    this.onCustomSubmitted,
    this.amountErrorText,
    this.showSkipButton = true,
    super.key,
  }) : assert(
         type != UncertaintyType.audioVideoMismatch || frameThumbnail != null,
       );

  final UncertaintyType type;
  final String question;
  final List<UncertaintyOptionChoice> options;
  final TextEditingController amountController;
  final String? selectedOptionId;
  final double? evidenceTimestampS;
  final String? evidenceSnippet;
  final String? disabledEvidenceNote;
  final String? headerLabel;
  final bool evidencePlaying;
  final Widget? frameThumbnail;
  final QuantityUnit initialUnit;
  final ValueChanged<String> onOptionSelected;
  final VoidCallback? onPlayEvidence;
  final VoidCallback onSkip;
  final ValueChanged<QuantityUnit>? onUnitChanged;
  final ValueChanged<String>? onCustomAmountChanged;
  final void Function(String amount, QuantityUnit unit)? onCustomSubmitted;
  final String? amountErrorText;
  final bool showSkipButton;

  @override
  State<UncertaintyCard> createState() => _UncertaintyCardState();
}

class _UncertaintyCardState extends State<UncertaintyCard> {
  late QuantityUnit _selectedUnit = widget.initialUnit;

  @override
  void didUpdateWidget(covariant UncertaintyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialUnit != widget.initialUnit) {
      _selectedUnit = widget.initialUnit;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final isMismatch = widget.type == UncertaintyType.audioVideoMismatch;

    return StickerCard(
      backgroundColor: isMismatch ? OB.seaTint : OB.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.headerLabel != null) ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: OB.sunshine,
                  border: Border.all(color: OB.black, width: OB.outlineSmall),
                  borderRadius: BorderRadius.circular(OB.radiusPill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.pan_tool_alt_rounded, size: 16),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        widget.headerLabel!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(color: OB.black),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (isMismatch) ...[
            SizedBox(
              height: 120,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(OB.radiusInput),
                child: ExcludeSemantics(child: widget.frameThumbnail!),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            widget.question,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: OB.black),
          ),
          const SizedBox(height: 12),
          _evidenceRow(context, strings),
          if (widget.options.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.options
                  .map(
                    (option) => PopChip(
                      label: option.label,
                      selected: widget.selectedOptionId == option.id,
                      onSelected: (_) => widget.onOptionSelected(option.id),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: BowlyInput(
                  controller: widget.amountController,
                  hintText: strings.customAmountHint,
                  errorText: widget.amountErrorText,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: widget.onCustomAmountChanged,
                  onSubmitted: (amount) =>
                      widget.onCustomSubmitted?.call(amount, _selectedUnit),
                ),
              ),
              const SizedBox(width: 8),
              _unitPicker(context, strings),
            ],
          ),
          if (widget.showSkipButton) ...[
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: BowlyButton(
                label: strings.skip,
                variant: BowlyButtonVariant.ghost,
                onPressed: widget.onSkip,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _evidenceRow(BuildContext context, AppLocalizations strings) {
    final timestamp = widget.evidenceTimestampS;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: OB.sand,
        border: Border.all(color: OB.black, width: OB.outlineSmall),
        borderRadius: BorderRadius.circular(OB.radiusInput),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                enabled: widget.onPlayEvidence != null,
                label: strings.playEvidence,
                child: GestureDetector(
                  onTap: widget.onPlayEvidence,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: widget.onPlayEvidence == null
                          ? OB.white
                          : OB.lagoon,
                      border: Border.all(
                        color: OB.black,
                        width: OB.outlineSmall,
                      ),
                      borderRadius: BorderRadius.circular(OB.radiusPill),
                      boxShadow: widget.onPlayEvidence == null
                          ? const []
                          : const [OB.buttonShadow],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.evidencePlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: widget.onPlayEvidence == null
                              ? OB.textSecondary
                              : OB.black,
                          size: 20,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          strings.playEvidence,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: OB.black),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (timestamp != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatTimestamp(timestamp),
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: OB.black),
                  ),
                ),
              ],
            ],
          ),
          if (widget.evidenceSnippet != null &&
              widget.evidenceSnippet!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '“${widget.evidenceSnippet}”',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: OB.black, fontStyle: FontStyle.italic),
            ),
          ],
          if (widget.disabledEvidenceNote != null) ...[
            const SizedBox(height: 4),
            Text(
              widget.disabledEvidenceNote!,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: OB.black),
            ),
          ],
        ],
      ),
    );
  }

  Widget _unitPicker(BuildContext context, AppLocalizations strings) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      width: 124,
      padding: const EdgeInsetsDirectional.only(start: 8, end: 4),
      decoration: BoxDecoration(
        color: OB.white,
        border: Border.all(color: OB.black, width: OB.outline),
        borderRadius: BorderRadius.circular(OB.radiusInput),
      ),
      child: DropdownButton<QuantityUnit>(
        value: _selectedUnit,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        dropdownColor: OB.white,
        iconEnabledColor: OB.black,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: OB.black),
        items: QuantityUnit.values
            .map(
              (unit) => DropdownMenuItem(
                value: unit,
                child: Text(
                  unit.localizedLabel(strings),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (unit) {
          if (unit == null) {
            return;
          }
          setState(() => _selectedUnit = unit);
          widget.onUnitChanged?.call(unit);
        },
      ),
    );
  }

  String _formatTimestamp(double timestampS) {
    final seconds = timestampS.floor();
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }
}
