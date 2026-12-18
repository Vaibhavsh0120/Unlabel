import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../core/layout/window_layout.dart';
import 'ui_components.dart';

enum StudioSection { overview, nutrition, ingredients, claims, sources, sugar }

/// Typed section boundaries keep navigation independent of displayed wording.
class StudioSectionTitle extends SectionTitle {
  const StudioSectionTitle(
    this.section,
    super.title, {
    super.topSpacing,
    super.key,
  });
  final StudioSection section;
}

class StudioBlock {
  const StudioBlock(this.section, this.title, this.children);
  final StudioSection section;
  final String title;
  final List<Widget> children;
}

class LabelStudioLayout extends StatefulWidget {
  const LabelStudioLayout({
    required this.header,
    required this.blocks,
    super.key,
  });
  final Widget header;
  final List<StudioBlock> blocks;
  @override
  State<LabelStudioLayout> createState() => _LabelStudioLayoutState();
}

class _LabelStudioLayoutState extends State<LabelStudioLayout> {
  final _scroll = ScrollController();
  double _tabHeight(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(18) + 32).clamp(60.0, 120.0);
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  final _anchors = <StudioSection, GlobalKey>{};
  StudioSection _selected = StudioSection.overview;

  void _go(StudioSection section) {
    if (!_scroll.hasClients) return;
    double offset = 0;
    if (section != StudioSection.overview) {
      final target = _anchors[section]?.currentContext?.findRenderObject();
      if (target == null) return;
      offset =
          RenderAbstractViewport.of(target)
              .getOffsetToReveal(target, 0)
              .offset -
          12;
    }
    setState(() => _selected = section);
    final position = _scroll.position;
    offset = offset.clamp(position.minScrollExtent, position.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(offset);
    } else {
      _scroll.animateTo(
        offset,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final theme = Theme.of(context);
      final compact = constraints.maxWidth < 600;
      final wide =
          WindowLayout.desktop(context) &&
          constraints.maxWidth >= 760 &&
          MediaQuery.textScalerOf(context).scale(16) < 25;
      final inset = compact ? 16.0 : 24.0;
      final pageWidth = constraints.maxWidth.clamp(0.0, 1480.0);
      final margin = (constraints.maxWidth - pageWidth) / 2 + inset;
      final used = <StudioBlock>{};
      Widget block(StudioBlock item) {
        final first = identical(
          widget.blocks.firstWhere((b) => b.section == item.section),
          item,
        );
        return Padding(
          key: first ? (_anchors[item.section] ??= GlobalKey()) : null,
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (item.title.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Semantics(
                    header: true,
                    child: Text(
                      item.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: compact ? 17 : 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ...item.children,
            ],
          ),
        );
      }

      List<StudioBlock> take(StudioSection section, {int? limit}) {
        final found = widget.blocks
            .where((b) => b.section == section)
            .take(limit ?? widget.blocks.length)
            .toList();
        used.addAll(found);
        return found;
      }

      final nutrition = take(StudioSection.nutrition, limit: 1);
      final ingredients = take(StudioSection.ingredients, limit: 1);
      final sugar = take(StudioSection.sugar);
      final evidence = take(StudioSection.overview);
      // The tallest block used to reserve an entire row. Let each new
      // section follow the shortest column, including after a disclosure opens.
      final rest = widget.blocks.where((b) => !used.contains(b));
      final ordered = [
        ...nutrition,
        ...ingredients,
        ...sugar,
        ...evidence,
        ...rest.where((b) => b.section == StudioSection.claims),
        ...rest.where((b) => b.section != StudioSection.claims),
      ];
      final available = constraints.maxWidth - 2 * margin;
      final count = wide && available >= 760
          ? (available >= 1190 &&
                    MediaQuery.textScalerOf(context).scale(16) < 20
                ? 3
                : 2)
          : 1;
      final children = ordered.map(block).toList();
      final body = count == 1 || children.length < 2
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            )
          : _ResultColumns(
              key: const Key('results-desktop-columns'),
              count: count.clamp(1, children.length),
              children: children,
            );
      return CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(margin, 20, margin, 16),
            sliver: SliverToBoxAdapter(child: widget.header),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _StudioTabs(
              height: _tabHeight(context),
              background: theme.colorScheme.surface,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: margin),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (section, title) in const [
                        (StudioSection.overview, 'Overview'),
                        (StudioSection.nutrition, 'Nutrition'),
                        (StudioSection.ingredients, 'Ingredients'),
                        (StudioSection.claims, 'Claims'),
                        (StudioSection.sources, 'Sources'),
                      ])
                        if (section == StudioSection.overview ||
                            widget.blocks.any((b) => b.section == section))
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: TextButton(
                              key: ValueKey('studio-tab-${section.name}'),
                              style: TextButton.styleFrom(
                                backgroundColor: _selected == section
                                    ? const Color(0xff155b4b)
                                    : Colors.transparent,
                                foregroundColor: _selected == section
                                    ? Colors.white
                                    : theme.colorScheme.onSurface,
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 12 : 18,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => _go(section),
                              child: Text(title),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              margin,
              20,
              margin,
              40 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverToBoxAdapter(child: body),
          ),
        ],
      );
    },
  );
}

class _StudioTabs extends SliverPersistentHeaderDelegate {
  _StudioTabs({
    required this.child,
    required this.background,
    this.height = 60,
  });
  final Widget child;
  final Color background;
  final double height;
  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => Material(
    color: background,
    child: SizedBox.expand(
      child: Align(alignment: Alignment.centerLeft, child: child),
    ),
  );
  @override
  bool shouldRebuild(covariant _StudioTabs oldDelegate) => true;
}

class _ResultColumns extends MultiChildRenderObjectWidget {
  const _ResultColumns({
    required this.count,
    required super.children,
    super.key,
  });
  final int count;
  @override
  _ColumnFlow createRenderObject(BuildContext context) =>
      _ColumnFlow(count, Directionality.of(context));
  @override
  void updateRenderObject(BuildContext context, _ColumnFlow renderObject) =>
      renderObject.configure(count, Directionality.of(context));
}

class _FlowData extends ContainerBoxParentData<RenderBox> {}

/// A single scroll surface keeps section links and keyboard focus in the
/// normal widget tree. No intrinsic measurement or off-screen duplicate cards.
class _ColumnFlow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FlowData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FlowData> {
  _ColumnFlow(this._count, this._direction);
  int _count;
  TextDirection _direction;

  void configure(int count, TextDirection direction) {
    if (count == _count && direction == _direction) return;
    _count = count;
    _direction = direction;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FlowData) {
      child.parentData = _FlowData();
    }
  }

  @override
  void performLayout() {
    const gap = 16.0;
    final width = (constraints.maxWidth - gap * (_count - 1)) / _count;
    final heights = List.filled(_count, 0.0);
    final cell = BoxConstraints.tightFor(width: width);
    for (var child = firstChild; child != null; child = childAfter(child)) {
      var lane = 0;
      for (var i = 1; i < _count; i++) {
        if (heights[i] < heights[lane]) lane = i;
      }
      child.layout(cell, parentUsesSize: true);
      final data = child.parentData! as _FlowData;
      final index = _direction == TextDirection.ltr ? lane : _count - 1 - lane;
      data.offset = Offset(index * (width + gap), heights[lane]);
      heights[lane] += child.size.height;
    }
    size = constraints.constrain(
      Size(constraints.maxWidth, heights.reduce((a, b) => a > b ? a : b)),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
