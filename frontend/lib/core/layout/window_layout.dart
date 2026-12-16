import 'package:flutter/widgets.dart';

/// Select the navigation and page composition from the full app window.
/// A sidebar, a keyboard or a sheet can make a local panel much narrower.
/// Each panel still measures its own available space for controls and cards.
abstract final class WindowLayout {
  static bool wideWindow(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final tabletLandscape =
        size.width >= 960 && size.width > size.height && size.height >= 520;
    return size.width >= 1200 || tabletLandscape;
  }

  static bool desktop(BuildContext context) =>
      wideWindow(context) && MediaQuery.textScalerOf(context).scale(14) <= 21;
}
