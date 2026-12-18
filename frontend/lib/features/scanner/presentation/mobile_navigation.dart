import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/interaction/ui_feedback.dart';
import '../../../core/widgets/glass_panel.dart';

import 'ui_components.dart';

class MobileNavigation extends StatefulWidget {
  const MobileNavigation({
    required this.selectedIndex,
    required this.onDestinationSelected,
    super.key,
  }) : assert(selectedIndex >= -1 && selectedIndex < 4);

  /// -1 leaves all destinations unselected on the missing-page screen.
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  State<MobileNavigation> createState() => _MobileNavigationState();
}

enum _NavigationDrag { hold, slide }

class _MobileNavigationState extends State<MobileNavigation>
    with WidgetsBindingObserver {
  double? _dragCenter;
  int? _dragCandidate;
  _NavigationDrag? _dragKind;
  bool _slideAllowed = false;
  bool get _holding => _dragKind != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(MobileNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _dragKind = null;
      _dragCenter = null;
      _dragCandidate = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _cancel();
  }

  void _cancel() {
    if (!_holding) return;
    setState(() {
      _dragKind = null;
      _dragCenter = null;
      _dragCandidate = null;
    });
  }

  void _commit() {
    final target = _dragCandidate;
    _cancel();
    if (target != null && target != widget.selectedIndex) {
      widget.onDestinationSelected(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // The home-indicator area already includes breathing room. Use its upper
    // half to lower the floating pill while keeping every control above it.
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16 + MediaQuery.paddingOf(context).left,
        8,
        16 + MediaQuery.paddingOf(context).right,
        (MediaQuery.paddingOf(context).bottom - 12).clamp(4.0, 40.0),
      ),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(34),
                boxShadow: [
                  BoxShadow(
                    color: colors.shadow.withValues(
                      alpha: theme.brightness == Brightness.dark ? .12 : .06,
                    ),
                    blurRadius: 24,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: GlassPanel(
                key: const Key('floating-navigation'),
                radius: 34,
                blur: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final slot = constraints.maxWidth / 4;
                      // All four destinations share the width of the longest
                      // label, even when the selected weight changes.
                      final style = Theme.of(context).textTheme.labelSmall!;
                      final scaler = MediaQuery.textScalerOf(context);
                      final measure = TextPainter(
                        text: TextSpan(
                          text: 'Compare',
                          style: style.copyWith(fontWeight: FontWeight.w700),
                        ),
                        textDirection: Directionality.of(context),
                        textScaler: scaler,
                        maxLines: 1,
                      )..layout();
                      final labelScale = measure.width > slot - 6
                          ? TextScaler.linear(
                              ((slot - 6) / measure.width).clamp(0.01, 1) *
                                  scaler.scale(style.fontSize!) /
                                  style.fontSize!,
                            )
                          : scaler;
                      measure.dispose();
                      final rtl =
                          Directionality.of(context) == TextDirection.rtl;
                      int logicalSlot(double x) {
                        final physical = (x / slot).floor().clamp(0, 3);
                        return rtl ? 3 - physical : physical;
                      }

                      void move(double x) {
                        if (!_holding) return;
                        final candidate = logicalSlot(x);
                        if (_dragCandidate != candidate) {
                          unawaited(UiFeedback.selection());
                        }
                        setState(() {
                          _dragCenter = x.clamp(
                            slot / 2,
                            constraints.maxWidth - slot / 2,
                          );
                          _dragCandidate = candidate;
                        });
                      }

                      final physicalSelected = rtl
                          ? 3 - widget.selectedIndex
                          : widget.selectedIndex;
                      final left = _dragCenter == null
                          ? physicalSelected * slot
                          : _dragCenter! - slot / 2;
                      return Listener(
                        // An accepted Flutter drag can end on PointerCancel.
                        // Clear the preview before the recognizer ends it.
                        onPointerCancel: (_) => _cancel(),
                        child: GestureDetector(
                          key: const Key('navigation-slide-gesture'),
                          behavior: HitTestBehavior.translucent,
                          excludeFromSemantics: true,
                          dragStartBehavior: DragStartBehavior.down,
                          onHorizontalDragDown: (details) {
                            _slideAllowed =
                                logicalSlot(details.localPosition.dx) ==
                                widget.selectedIndex;
                          },
                          onHorizontalDragStart: (details) {
                            if (!_slideAllowed) return;
                            _dragKind = _NavigationDrag.slide;
                            move(details.localPosition.dx);
                          },
                          onHorizontalDragUpdate: (details) {
                            if (_dragKind == _NavigationDrag.slide) {
                              move(details.localPosition.dx);
                            }
                          },
                          onHorizontalDragCancel: () {
                            if (_dragKind == _NavigationDrag.slide) _cancel();
                          },
                          onHorizontalDragEnd: (_) {
                            if (_dragKind == _NavigationDrag.slide) _commit();
                          },
                          onLongPressStart: (details) {
                            if (logicalSlot(details.localPosition.dx) !=
                                widget.selectedIndex) {
                              return;
                            }
                            _dragKind = _NavigationDrag.hold;
                            move(details.localPosition.dx);
                          },
                          onLongPressMoveUpdate: (details) =>
                              move(details.localPosition.dx),
                          onLongPressCancel: () {
                            if (_dragKind == _NavigationDrag.hold) _cancel();
                          },
                          onLongPressEnd: (_) {
                            if (_dragKind == _NavigationDrag.hold) _commit();
                          },
                          child: Stack(
                            children: [
                              if (widget.selectedIndex >= 0)
                                AnimatedPositioned(
                                  duration:
                                      _holding ||
                                          MediaQuery.disableAnimationsOf(
                                            context,
                                          )
                                      ? Duration.zero
                                      : const Duration(milliseconds: 180),
                                  curve: Curves.easeOutCubic,
                                  left: left,
                                  top: 0,
                                  bottom: 0,
                                  width: slot,
                                  child: IgnorePointer(
                                    child: DecoratedBox(
                                      key: const Key(
                                        'navigation-active-indicator',
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.primaryContainer,
                                        borderRadius: BorderRadius.circular(26),
                                        border: Border.all(
                                          color: colors.primary.withValues(
                                            alpha: .22,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (var index = 0; index < 4; index++)
                                    Expanded(
                                      child: _Destination(
                                        labelScale: labelScale,
                                        index: index,
                                        selected: widget.selectedIndex == index,
                                        highlighted:
                                            (_dragCandidate ??
                                                widget.selectedIndex) ==
                                            index,
                                        onTap: () =>
                                            widget.onDestinationSelected(index),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.labelScale,
    required this.index,
    required this.selected,
    required this.highlighted,
    required this.onTap,
  });
  final TextScaler labelScale;
  final int index;
  final bool selected;
  final bool highlighted;
  final VoidCallback onTap;
  static const _labels = ['Home', 'Scan', 'Compare', 'Saved'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = highlighted
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: _labels[index],
      hint: selected ? 'Hold and slide to choose a screen' : null,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key('mobile-nav-$index'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56, minWidth: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _destinationIcon(index, color),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _labels[index],
                        maxLines: 1,
                        textScaler: labelScale,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: color,
                          fontWeight: highlighted
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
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

Widget _destinationIcon(int index, Color color) => switch (index) {
  0 => FeatureIcon('home', size: 24, color: color),
  1 => FeatureIcon('scanner', size: 24, color: color),
  2 => Icon(Icons.balance_outlined, size: 24, color: color),
  _ => FeatureIcon('bookmark', size: 24, color: color),
};
