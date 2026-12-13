import 'package:material_ui/material_ui.dart';

class PageHeading extends StatelessWidget {
  final String title, subtitle;
  final Widget? action;
  const PageHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: LayoutBuilder(
      builder: (context, size) {
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
        return size.maxWidth > 650 && action != null
            ? Row(
                children: [
                  Expanded(child: content),
                  const SizedBox(width: 20),
                  action!,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  content,
                  if (action != null) ...[const SizedBox(height: 16), action!],
                ],
              );
      },
    ),
  );
}

class PageScroll extends StatelessWidget {
  final List<Widget> children;
  final String? storageKey;
  const PageScroll({super.key, required this.children, this.storageKey});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) => ListView(
      key: storageKey == null ? null : PageStorageKey(storageKey),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        size.maxWidth < 600 ? 16 : 32,
        16,
        size.maxWidth < 600 ? 16 : 32,
        32,
      ),
      children: children,
    ),
  );
}

class ResponsivePair extends StatelessWidget {
  final Widget first, second;
  final double breakpoint;
  const ResponsivePair({
    super.key,
    required this.first,
    required this.second,
    this.breakpoint = 620,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final scaled = MediaQuery.textScalerOf(context).scale(14) > 19;
      return size.maxWidth < breakpoint || scaled
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [first, const SizedBox(height: 16), second],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: first),
                const SizedBox(width: 20),
                Expanded(child: second),
              ],
            );
    },
  );
}

class ToneChip extends StatelessWidget {
  final String label;
  final Color? color;
  final IconData? icon;
  final bool inverted;
  const ToneChip({
    super.key,
    required this.label,
    this.color,
    this.icon,
    this.inverted = false,
  });
  @override
  Widget build(BuildContext context) {
    final tone = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: inverted
            ? Colors.white.withValues(alpha: .13)
            : tone.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: inverted ? Colors.white : tone),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: inverted ? Colors.white : tone),
            ),
          ),
        ],
      ),
    );
  }
}

class InfoNote extends StatelessWidget {
  final String text;
  final IconData icon;
  const InfoNote(
    this.text, {
    super.key,
    this.icon = Icons.info_outline_rounded,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    ),
  );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, description;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 8),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary
                  .withValues(alpha: .07),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 30,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Text(
              description,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
