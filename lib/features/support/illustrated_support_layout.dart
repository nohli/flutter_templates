import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class IllustratedSupportLayout extends StatelessWidget {
  const IllustratedSupportLayout({
    required this.illustrationPath,
    required this.content,
    required this.action,
    super.key,
  });

  final String illustrationPath;
  final List<Widget> content;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // The bundled illustrations are 600 px square
        final nativeIllustrationSize = 600 / MediaQuery.devicePixelRatioOf(context);
        final availableWidth = math.max(0.0, constraints.maxWidth - 48);
        final illustrationSize = math.min(nativeIllustrationSize, math.min(availableWidth, constraints.maxHeight / 3));

        return Column(
          children: <Widget>[
            Expanded(
              child: CustomScrollView(
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: Column(
                            children: <Widget>[
                              Image.asset(
                                illustrationPath,
                                width: illustrationSize,
                                height: illustrationSize,
                                fit: BoxFit.contain,
                                excludeFromSemantics: true,
                              ),
                              ...content,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(padding: EdgeInsets.fromLTRB(24, 12, 24, MediaQuery.paddingOf(context).bottom + 24), child: action),
          ],
        );
      },
    );
  }
}
