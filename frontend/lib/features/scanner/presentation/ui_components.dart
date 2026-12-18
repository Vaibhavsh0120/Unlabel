import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/glass_panel.dart';

import 'depth_artwork.dart';

/// Decorative artwork fits inside a reserved box, including its motion inset.
/// It never owns a gesture or accessibility node and pauses while scrolling or
/// outside the viewport.
class CornerArtwork extends StatelessWidget {
  const CornerArtwork({
    required this.asset,
    this.height = 220,
    this.scale = 1,
    this.alignment = Alignment.bottomRight,
    this.animate = true,
    super.key,
  });
  final String asset;
  final double height, scale;
  final Alignment alignment;
  final bool animate;
  @override
  Widget build(BuildContext context) {
    final illustration = Transform.scale(
      scale: scale.clamp(.1, 1.0),
      alignment: alignment,
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        width: double.infinity,
        height: height,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const SizedBox.expand(),
      ),
    );
    return ExcludeSemantics(
      child: IgnorePointer(
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: animate
                ? DepthArtwork(
                    scene: asset.contains('/insights/')
                        ? ArtworkScene.insight
                        : ArtworkScene.library,
                    child: illustration,
                  )
                : illustration,
          ),
        ),
      ),
    );
  }
}

/// Keep the text column stable, but let the clip and zoom affordance hug the
/// actual photo. A tight square would letterbox wide packets and tall bottles.
class ProductPhotoFrame extends StatelessWidget {
  const ProductPhotoFrame({
    required this.edge,
    required this.name,
    required this.child,
    this.zoomUrl,
    super.key,
  });

  final double edge;
  final String name;
  final String? zoomUrl;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final clipped = ClipRRect(
      borderRadius: BorderRadius.circular(edge < 100 ? 8 : 12),
      child: child,
    );
    return SizedBox(
      width: edge,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: edge),
          child: zoomUrl == null
              ? clipped
              : ExpandableProductPhoto(
                  name: name,
                  url: zoomUrl!,
                  child: clipped,
                ),
        ),
      ),
    );
  }
}

/// Shows the original public image. Local session photos never use a URL.
class ExpandableProductPhoto extends StatelessWidget {
  const ExpandableProductPhoto({
    required this.url,
    required this.name,
    required this.child,
    super.key,
  });
  final String url, name;
  final Widget child;

  Future<void> _show(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 6, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close photo',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Flexible(
              child: InteractiveViewer(
                maxScale: 4,
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                  semanticLabel: name,
                  errorBuilder: (_, _, _) =>
                      const Center(child: Text('Photo unavailable')),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Enlarge photo of $name',
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _show(context),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          Positioned(
            right: -3,
            bottom: -3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xe6094037),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x8078efd2)),
              ),
              child: const Padding(
                padding: EdgeInsets.all(5),
                child: Icon(
                  Icons.zoom_in_rounded,
                  size: 17,
                  color: Color(0xffe0fff6),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class FeatureIcon extends StatelessWidget {
  const FeatureIcon(this.name, {this.size = 26, this.color, super.key});

  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => name == 'leaf'
      ? BrandLeaf(
          size: size,
          color: color ?? Theme.of(context).colorScheme.primary,
        )
      : SvgPicture.asset(
          'assets/icons/$name-linear.svg',
          width: size,
          height: size,
          colorFilter: ColorFilter.mode(
            color ?? Theme.of(context).colorScheme.primary,
            BlendMode.srcIn,
          ),
          excludeFromSemantics: true,
        );
}

class PageBody extends StatelessWidget {
  const PageBody({
    required this.children,
    this.maxWidth = 1000,
    this.padding,
    super.key,
  });

  final List<Widget> children;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding:
                padding ??
                EdgeInsets.fromLTRB(
                  MediaQuery.sizeOf(context).width < 400 ? 16 : 24,
                  MediaQuery.sizeOf(context).width < 600 ? 20 : 28,
                  MediaQuery.sizeOf(context).width < 400 ? 16 : 24,
                  40 + MediaQuery.paddingOf(context).bottom,
                ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    ),
  );
}

class SectionCard extends StatelessWidget {
  const SectionCard({required this.child, this.padding = 24, super.key});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.transparent,
    child: GlassPanel(
      border: false,
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    ),
  );
}

class StatusNotice extends StatelessWidget {
  const StatusNotice({
    required this.title,
    required this.message,
    this.action,
    this.icon = Icons.info_outline,
    super.key,
  });

  final String title;
  final String message;
  final Widget? action;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 32, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(message, style: theme.textTheme.bodyLarge),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

class BusyNotice extends StatelessWidget {
  const BusyNotice(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        children: [
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(message)),
        ],
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    this.trailing,
    this.compact = false,
    this.topSpacing,
    super.key,
  });

  final String title;
  final Widget? trailing;
  final bool compact;
  final double? topSpacing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      top: topSpacing ?? (compact ? 16 : 32),
      bottom: compact ? 8 : 16,
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 8,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Explicit shortcuts only. A suggestion starts a search, never a selection.
class ProductSearchIdeas extends StatelessWidget {
  const ProductSearchIdeas({required this.onSearch, super.key});
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final query in const [
        'Maggi',
        'Biscuits',
        'Chips',
        'Kurkure',
        'Tea',
        'Cola',
      ])
        ActionChip(
          avatar: const Icon(Icons.search, size: 18),
          label: Text(query),
          onPressed: () => onSearch(query),
        ),
    ],
  );
}
