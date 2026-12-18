import 'package:flutter/material.dart';

/// The welcome page, guest profile and sign-in scene share decoded images.
abstract final class AuthArtwork {
  static const mascot = 'assets/artwork/auth/mascot.webp';
  static const sprout = 'assets/artwork/auth/sprout.webp';
  static String garden(bool dark) =>
      'assets/artwork/auth/garden${dark ? '-dark' : ''}.webp';

  static List<String> layers(bool dark) => [mascot, sprout, garden(dark)];

  static Future<void> warmGuestProfile(BuildContext context) async {
    final dark = Theme.of(context).brightness == Brightness.dark;
    for (final layer in layers(dark)) {
      if (!context.mounted) return;
      await precacheImage(AssetImage(layer), context, onError: (_, _) {});
    }
  }
}
