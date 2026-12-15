import 'package:material_ui/material_ui.dart';

import '../fitness_app_theme.dart';
import '../../../../l10n/localizations.dart';

const _stepSize = 38.0;
const _datePadding = 8.0;
const _calendarIconSize = 18.0;
const _calendarGap = 8.0;
const _dateStyle = TextStyle(
  fontFamily: FitnessAppTheme.fontName,
  fontWeight: FontWeight.normal,
  fontSize: 18,
  letterSpacing: -0.2,
);

class SampleDateHeader extends StatelessWidget {
  const SampleDateHeader({super.key});

  static double singleLineWidth(BuildContext context) {
    final label = TextPainter(
      text: TextSpan(text: context.l10n.sample15May, style: _dateStyle),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = label.width + 2 * (_stepSize + _datePadding) + _calendarIconSize + _calendarGap;
    label.dispose();

    return width;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final navigationColor = colors.brightness == Brightness.dark ? colors.onSurfaceVariant : FitnessAppTheme.grey;
    final useLargeTextLayout = MediaQuery.textScalerOf(context).scale(1) >= 2;
    final previousDay = SizedBox.square(
      dimension: _stepSize,
      child: Icon(Icons.keyboard_arrow_left, color: navigationColor),
    );
    final nextDay = SizedBox.square(
      dimension: _stepSize,
      child: Icon(Icons.keyboard_arrow_right, color: navigationColor),
    );
    return Semantics(
      label: context.l10n.sampleDay15May,
      excludeSemantics: true,
      child: useLargeTextLayout
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(mainAxisSize: MainAxisSize.min, children: <Widget>[previousDay, nextDay]),
                const _SampleDateLabel(expand: true),
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                previousDay,
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: _datePadding),
                  child: _SampleDateLabel(),
                ),
                nextDay,
              ],
            ),
    );
  }
}

class _SampleDateLabel extends StatelessWidget {
  const _SampleDateLabel({this.expand = false});

  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final navigationColor = colors.brightness == Brightness.dark ? colors.onSurfaceVariant : FitnessAppTheme.grey;
    final label = Text(
      context.l10n.sample15May,
      textAlign: TextAlign.left,
      style: _dateStyle.copyWith(color: colors.onSurface),
    );
    return Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(right: _calendarGap),
          child: Icon(Icons.calendar_today, color: navigationColor, size: _calendarIconSize),
        ),
        if (expand) Expanded(child: label) else label,
      ],
    );
  }
}
