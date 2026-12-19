import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';

enum QuantityQualifier {
  exact,
  approx,
  vague,
  missing;

  String get wireValue => name;

  static QuantityQualifier fromWireValue(String value) =>
      QuantityQualifier.values.firstWhere(
        (qualifier) => qualifier.wireValue == value,
        orElse: () => throw ArgumentError.value(
          value,
          'value',
          'Unknown Quantity qualifier',
        ),
      );
}

enum QuantityUnit {
  tsp,
  tbsp,
  cup,
  ml,
  l,
  g,
  kg,
  piece,
  pinch,
  handful,
  toTaste,
  other;

  String get wireValue => this == QuantityUnit.toTaste ? 'to_taste' : name;

  static QuantityUnit fromWireValue(String value) =>
      QuantityUnit.values.firstWhere(
        (unit) => unit.wireValue == value,
        orElse: () =>
            throw ArgumentError.value(value, 'value', 'Unknown Quantity unit'),
      );
}

extension QuantityUnitLocalization on QuantityUnit {
  String localizedLabel(AppLocalizations strings) => switch (this) {
    QuantityUnit.tsp => strings.unitTsp,
    QuantityUnit.tbsp => strings.unitTbsp,
    QuantityUnit.cup => strings.unitCup,
    QuantityUnit.ml => strings.unitMl,
    QuantityUnit.l => strings.unitL,
    QuantityUnit.g => strings.unitG,
    QuantityUnit.kg => strings.unitKg,
    QuantityUnit.piece => strings.unitPiece,
    QuantityUnit.pinch => strings.unitPinch,
    QuantityUnit.handful => strings.unitHandful,
    QuantityUnit.toTaste => strings.toTaste,
    QuantityUnit.other => strings.unitOther,
  };
}

class QuantityText extends StatelessWidget {
  const QuantityText({
    required this.value,
    required this.unit,
    required this.qualifier,
    super.key,
  }) : assert(value == null || value >= 0);

  final num? value;
  final QuantityUnit unit;
  final QuantityQualifier qualifier;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;

    if (qualifier == QuantityQualifier.vague ||
        qualifier == QuantityQualifier.missing ||
        value == null ||
        unit == QuantityUnit.toTaste) {
      return Text(
        strings.toTaste,
        style: GoogleFonts.baloo2(
          color: OB.black,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    final formattedValue = _formatNumber(value!);
    final quantity = qualifier == QuantityQualifier.approx
        ? strings.approximateQuantity(formattedValue)
        : formattedValue;
    final unitLabel = unit.localizedLabel(strings);

    return Text(
      '$quantity $unitLabel',
      style: GoogleFonts.baloo2(
        color: OB.black,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  String _formatNumber(num input) {
    final number = input.toDouble();
    final whole = number.floor();
    final remainder = number - whole;
    final fraction = switch (remainder) {
      _ when (remainder - 0.5).abs() < 0.002 => '½',
      _ when (remainder - 0.25).abs() < 0.002 => '¼',
      _ when (remainder - 0.75).abs() < 0.002 => '¾',
      _ when (remainder - (1 / 3)).abs() < 0.002 => '⅓',
      _ => null,
    };

    if (fraction != null) {
      return whole == 0 ? fraction : '$whole$fraction';
    }

    if (remainder < 0.002) {
      return whole.toString();
    }

    return number
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}
