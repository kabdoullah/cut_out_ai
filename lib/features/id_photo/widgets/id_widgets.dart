import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/square_icon_button.dart';
import '../models/id_catalog.dart';
import '../providers/id_photo_view_model.dart';

/// "Photo d'identité" title, back button and the 5-segment progress.
class IdStepHeader extends StatelessWidget {
  final IdStep step;
  final VoidCallback onBack;

  const IdStepHeader({super.key, required this.step, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progress = step.progress ?? 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SquareIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Retour',
                onPressed: onBack,
              ),
              const SizedBox(width: 12),
              Text('Photo d\'identité', style: theme.textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            label: 'Étape $progress sur 5, ${IdStep.names[progress - 1]}',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 5; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          height: 4,
                          decoration: BoxDecoration(
                            color: i < progress
                                ? colorScheme.primary
                                : colorScheme.outline,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Étape $progress sur 5 · ${IdStep.names[progress - 1]}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A step's layout: scrollable content, actions pinned at the bottom.
class IdStepLayout extends StatelessWidget {
  final List<Widget> children;
  final List<Widget> actions;
  final ScrollController? controller;

  const IdStepLayout({
    super.key,
    required this.children,
    this.actions = const [],
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  actions[i],
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Big step title and its explanation.
class IdTitle extends StatelessWidget {
  final String title;
  final String? text;

  const IdTitle(this.title, {super.key, this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: theme.textTheme.headlineLarge),
        ),
        if (text != null) ...[
          const SizedBox(height: 6),
          Text(
            text!,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontSize: 15,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// A drawn flag, 3 bands (+ canton).
class FlagSwatch extends StatelessWidget {
  final IdFlag flag;
  final double width;
  final double height;

  const FlagSwatch({
    super.key,
    required this.flag,
    this.width = 28,
    this.height = 20,
  });

  @override
  Widget build(BuildContext context) {
    final bands = [
      for (final c in flag.colors) Expanded(child: ColoredBox(color: c)),
    ];
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        clipBehavior: Clip.antiAlias,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.black.withValues(alpha: 0.12)),
        ),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(4)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Stretch: empty ColoredBoxes would otherwise collapse to 0
            // across the bands' axis.
            flag.vertical
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: bands,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: bands,
                  ),
            if (flag.canton != null)
              Align(
                alignment: Alignment.topLeft,
                child: FractionallySizedBox(
                  widthFactor: 0.42,
                  heightFactor: 0.56,
                  child: ColoredBox(color: flag.canton!),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

IconData idDocumentIcon(IdDocumentIcon icon) => switch (icon) {
  IdDocumentIcon.passport => Icons.menu_book_rounded,
  IdDocumentIcon.card => Icons.badge_outlined,
  IdDocumentIcon.car => Icons.directions_car_outlined,
  IdDocumentIcon.visa => Icons.account_balance_outlined,
  IdDocumentIcon.residence => Icons.contact_mail_outlined,
};

/// Result of a check: vérifié, à vérifier, non conforme.
enum IdStatus {
  ok('Vérifié', Icons.check_rounded),
  manual('À vérifier', Icons.priority_high_rounded),
  ko('Non conforme', Icons.close_rounded);

  final String label;
  final IconData icon;

  const IdStatus(this.label, this.icon);

  Color color(AppPalette p) => switch (this) {
    ok => p.ok,
    manual => p.manual,
    ko => p.ko,
  };

  Color background(AppPalette p) => switch (this) {
    ok => p.okBackground,
    manual => p.manualBackground,
    ko => p.koBackground,
  };
}

/// Round status badge: the color is never the only signal (icon + text).
class StatusDot extends StatelessWidget {
  final IdStatus status;
  final double size;

  const StatusDot(this.status, {super.key, this.size = 26});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: status.background(palette),
        shape: BoxShape.circle,
      ),
      child: Icon(status.icon, size: size * 0.6, color: status.color(palette)),
    );
  }
}

/// A check line: status dot, label and detail.
class StatusRow extends StatelessWidget {
  final IdStatus status;
  final String label;
  final String detail;

  const StatusRow({
    super.key,
    required this.status,
    required this.label,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusDot(status),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    detail,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A tinted notice with an optional action (camera blocked, export error).
class NoticeBanner extends StatelessWidget {
  final IdStatus status;
  final IconData icon;
  final String title;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const NoticeBanner({
    super.key,
    required this.status,
    required this.icon,
    required this.title,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final ink = status.color(palette);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: status.background(palette),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: ink, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        text,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(foregroundColor: ink),
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A selectable card or row: accent border and tint when selected.
class ChoiceTile extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final String semanticLabel;
  final bool radio;
  final EdgeInsetsGeometry padding;

  const ChoiceTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    required this.semanticLabel,
    this.radio = true,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      button: !radio,
      inMutuallyExclusiveGroup: radio,
      checked: radio ? selected : null,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: selected ? colorScheme.primaryContainer : colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? colorScheme.primary : colorScheme.outline,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
