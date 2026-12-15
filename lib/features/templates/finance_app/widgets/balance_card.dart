import 'package:material_ui/material_ui.dart';

import '../../../../app/sdf_rounded_rectangle_border.dart';

import '../finance_app_theme.dart';
import '../finance_formatters.dart';
import '../../../../l10n/localizations.dart';

Color _gainColor(Brightness brightness) =>
    brightness == Brightness.dark ? FinanceAppTheme.mint : const Color(0xFF167A5B);

class BalanceCard extends StatelessWidget {
  const BalanceCard({required this.balanceIsVisible, required this.onToggleBalance, super.key});

  final bool balanceIsVisible;
  final VoidCallback onToggleBalance;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;
    final balance = balanceIsVisible ? formatCurrency(context, 24860.20) : '••••••';
    final income = formatCurrency(context, 4200, decimalDigits: 0);
    final spending = formatCurrency(context, -2340, decimalDigits: 0);
    final usesLargeText = MediaQuery.textScalerOf(context).scale(1) >= 2;
    final cardColor = isDark ? const Color(0xFF080C13) : colors.surface;
    final borderColor = isDark ? FinanceAppTheme.mint.withValues(alpha: 0.32) : colors.outlineVariant;
    final gridColor = isDark ? const Color(0x10FFFFFF) : colors.onSurface.withValues(alpha: 0.06);
    final dividerColor = isDark ? const Color(0x2EFFFFFF) : colors.outlineVariant;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        border: Border.all(color: borderColor),
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        boxShadow: FinanceAppTheme.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          Positioned.fill(child: CustomPaint(painter: _MarketGridPainter(gridColor))),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _BalanceHeader(balanceIsVisible: balanceIsVisible, onToggleBalance: onToggleBalance),
                const SizedBox(height: 14),
                _BalanceValue(balance: balance, balanceIsVisible: balanceIsVisible),
                const SizedBox(height: 10),
                const _BalanceTrend(),
                const SizedBox(height: 12),
                const _PortfolioSparkline(),
                const SizedBox(height: 14),
                Divider(color: dividerColor, height: 1),
                const SizedBox(height: 14),
                if (usesLargeText)
                  Column(
                    children: <Widget>[
                      _BalanceMetric(
                        label: context.l10n.income,
                        value: '+$income',
                        code: context.l10n.incomeAbbreviation,
                        positive: true,
                      ),
                      const SizedBox(height: 12),
                      _BalanceMetric(
                        label: context.l10n.spent,
                        value: spending,
                        code: context.l10n.out,
                        positive: false,
                      ),
                    ],
                  )
                else
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _BalanceMetric(
                          label: context.l10n.income,
                          value: '+$income',
                          code: context.l10n.incomeAbbreviation,
                          positive: true,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: _BalanceMetric(
                          label: context.l10n.spent,
                          value: spending,
                          code: context.l10n.out,
                          positive: false,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceHeader extends StatelessWidget {
  const _BalanceHeader({required this.balanceIsVisible, required this.onToggleBalance});

  final bool balanceIsVisible;
  final VoidCallback onToggleBalance;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;

    return Row(
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(color: _gainColor(colors.brightness), shape: BoxShape.circle),
          child: const SizedBox.square(dimension: 7),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            context.l10n.totalBalance,
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: TextStyle(
              color: isDark ? const Color(0xFFB9C3D5) : colors.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.3,
            ),
          ),
        ),
        IconButton(
          tooltip: balanceIsVisible ? context.l10n.hideBalance : context.l10n.showBalance,
          onPressed: onToggleBalance,
          style: IconButton.styleFrom(
            foregroundColor: isDark ? Colors.white : colors.onSurface,
            side: BorderSide(color: isDark ? const Color(0x3DFFFFFF) : colors.outlineVariant),
            shape: SdfRoundedRectangleBorder(
              devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
              borderRadius: const BorderRadius.all(Radius.circular(6)),
            ),
          ),
          icon: Icon(balanceIsVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18),
        ),
      ],
    );
  }
}

class _BalanceValue extends StatelessWidget {
  const _BalanceValue({required this.balance, required this.balanceIsVisible});

  final String balance;
  final bool balanceIsVisible;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;

    return Semantics(
      liveRegion: true,
      label: balanceIsVisible ? context.l10n.balanceValue(balance) : context.l10n.balanceHidden,
      child: ExcludeSemantics(
        child: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 180),
          child: Text(
            balance,
            key: ValueKey<bool>(balanceIsVisible),
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: TextStyle(
              color: isDark ? Colors.white : colors.onSurface,
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: -2,
              height: 0.95,
            ),
          ),
        ),
      ),
    );
  }
}

class _BalanceTrend extends StatelessWidget {
  const _BalanceTrend();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;
    final gainColor = _gainColor(colors.brightness);
    final percentage = formatPercentage(context, 0.124, decimalDigits: 1);

    return Semantics(
      label: context.l10n.balanceIncreasedValueThisMonth(percentage),
      child: ExcludeSemantics(
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 5,
          runSpacing: 4,
          children: <Widget>[
            Icon(Icons.north_east_rounded, size: 15, color: gainColor),
            Text(
              context.l10n.valueThisMonth(percentage),
              style: TextStyle(color: gainColor, fontSize: 11, fontWeight: FontWeight.w700),
            ),
            Text(
              '${context.l10n.clock(17, 42)} UTC',
              style: TextStyle(
                color: isDark ? const Color(0xFF7B8598) : colors.onSurfaceVariant,
                fontSize: 9,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PortfolioSparkline extends StatelessWidget {
  const _PortfolioSparkline();

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final color = _gainColor(Theme.of(context).brightness);

    return TweenAnimationBuilder<double>(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 950),
      curve: Curves.easeOutCubic,
      tween: Tween<double>(begin: 0, end: 1),
      builder: (BuildContext context, double progress, Widget? child) {
        return SizedBox(
          height: 72,
          width: double.infinity,
          child: CustomPaint(
            painter: _PortfolioLinePainter(progress: progress, color: color),
          ),
        );
      },
    );
  }
}

class _BalanceMetric extends StatelessWidget {
  const _BalanceMetric({required this.label, required this.value, required this.code, required this.positive});

  final String label;
  final String value;
  final String code;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;
    final lossColor = isDark ? FinanceAppTheme.coral : colors.error;
    final color = positive ? _gainColor(colors.brightness) : lossColor;

    return Row(
      children: <Widget>[
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.13),
            border: Border.all(color: color.withValues(alpha: 0.38)),
            borderRadius: const BorderRadius.all(Radius.circular(6)),
          ),
          alignment: Alignment.center,
          child: Text(
            code,
            style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 0.7),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                maxLines: 1,
                style: TextStyle(color: isDark ? const Color(0xFF8F99AB) : colors.onSurfaceVariant, fontSize: 10),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: TextStyle(
                  color: isDark ? Colors.white : colors.onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MarketGridPainter extends CustomPainter {
  const _MarketGridPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.6;
    for (var x = 0.0; x <= size.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y <= size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MarketGridPainter oldDelegate) => oldDelegate.color != color;
}

class _PortfolioLinePainter extends CustomPainter {
  const _PortfolioLinePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final linePath = Path()
      ..moveTo(0, size.height * 0.75)
      ..cubicTo(
        size.width * 0.12,
        size.height * 0.95,
        size.width * 0.22,
        size.height * 0.23,
        size.width * 0.36,
        size.height * 0.48,
      )
      ..cubicTo(
        size.width * 0.5,
        size.height * 0.72,
        size.width * 0.61,
        size.height * 0.18,
        size.width * 0.74,
        size.height * 0.31,
      )
      ..cubicTo(
        size.width * 0.84,
        size.height * 0.42,
        size.width * 0.9,
        size.height * 0.08,
        size.width,
        size.height * 0.15,
      );
    final metric = linePath.computeMetrics().first;
    final visiblePath = metric.extractPath(0, metric.length * progress);
    final fillPath = Path.from(visiblePath)
      ..lineTo(size.width * progress, size.height)
      ..lineTo(0, size.height)
      ..close();
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[color.withValues(alpha: 0.22), Colors.transparent],
      ).createShader(Offset.zero & size);
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas
      ..drawPath(fillPath, fillPaint)
      ..drawPath(visiblePath, linePaint);
  }

  @override
  bool shouldRepaint(covariant _PortfolioLinePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
