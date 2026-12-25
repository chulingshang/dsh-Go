// The drawer's top-level 置顶 section header and the pinned rows it reveals.

import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';
import '../../common/expand_reveal.dart';
import '../../common/pressable.dart';
import '../../theme/app_icons.dart';
import '../../theme/theme.dart';
import 'folder_header.dart' show DrawerFolderHeader;
import 'session_tile.dart';

/// The 置顶 section label as a real row button: same 44 height, 10 edges and
/// chevron turn as a folder header, without folder actions.
class DrawerPinnedHeader extends StatelessWidget {
  const DrawerPinnedHeader({super.key, required this.count, required this.collapsed, required this.onTap});

  final int count;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = DshColors.of(context);
    final open = !collapsed;
    return Semantics(
      button: true,
      expanded: open,
      label: l10n.commonPin,
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        scale: 0.985,
        behavior: HitTestBehavior.translucent,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            enableFeedback: false,
            splashFactory: rowSplash(context),
            customBorder: Squircle.border(AppShape.md),
            child: SizedBox(
              height: SessionTile.height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(l10n.commonPin, style: AppType.eyebrow(color: colors.textTertiary)),
                    ),
                    if (count > 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        '$count',
                        style: AppType.tabular(theme.textTheme.bodySmall!.copyWith(color: colors.textTertiary)),
                      ),
                    ],
                    const SizedBox(width: 4),
                    Transform.translate(
                      offset: const Offset(DrawerFolderHeader.chevronNudge, 0),
                      child: AnimatedRotation(
                        turns: open ? 0 : -0.25,
                        duration: AppMotion.of(context, AppMotion.collapse),
                        curve: AppMotion.collapseCurve,
                        child: Icon(AppIcons.expand, size: 18, color: colors.textTertiary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The pinned conversation rows under [DrawerPinnedHeader]. Once folded,
/// [ExpandReveal] removes them from the tree after the closing animation.
class DrawerPinnedBody extends StatelessWidget {
  const DrawerPinnedBody({super.key, required this.open, required this.childrenBuilder});

  final bool open;
  final List<Widget> Function() childrenBuilder;

  @override
  Widget build(BuildContext context) {
    return ExpandReveal(
      open: open,
      child: Builder(
        builder: (_) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: childrenBuilder(),
        ),
      ),
    );
  }
}
