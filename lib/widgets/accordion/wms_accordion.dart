import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../section_card.dart' show CardDepth;

/// Ported from app.js `acc(title, bodyHtml, open)` / `.acc`/`.acc-head`/`.acc-body`.
/// Adapts Flutter's ExpansionTile — it already gives open/closed chevron
/// rotation matching the source's `ic('chevdown')` behavior.
class WmsAccordion extends StatelessWidget {
  final String title;
  final Widget child;
  final bool initiallyExpanded;
  /// Optional widget shown inline with the title (e.g. an Edit button).
  /// Placed between the title text and the default expand/collapse chevron.
  final Widget? trailing;

  const WmsAccordion({
    super.key,
    required this.title,
    required this.child,
    this.initiallyExpanded = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    // Mark as a card so empty states inside it are not framed again.
    return CardDepth(child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      // A transparent Material between the coloured card and the tile, so
      // the header's ink splash / hover highlight is painted on top of the
      // card's background instead of hidden behind it.
      child: Material(
        type: MaterialType.transparency,
        child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
          childrenPadding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          iconColor: AppColors.textFaint,
          collapsedIconColor: AppColors.textFaint,
          title: trailing != null
              ? Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    trailing!,
                  ],
                )
              : Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
          children: [child],
        ),
      ),
      ),
    ));
  }
}
