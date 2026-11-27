/// Centralised design tokens for WakePoint.
///
/// Every screen must read spacing, radii and motion from here rather than
/// inventing local values. Colours come from [WakeColors] and the Material
/// colour scheme so light and dark themes stay consistent.
library;

import 'package:flutter/widgets.dart';

/// A 4-point spacing scale.
abstract final class AppSpace {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Standard horizontal screen inset.
  static const double screen = 20;

  static const SizedBox hXs = SizedBox(height: xs);
  static const SizedBox hSm = SizedBox(height: sm);
  static const SizedBox hMd = SizedBox(height: md);
  static const SizedBox hLg = SizedBox(height: lg);
  static const SizedBox hXl = SizedBox(height: xl);
  static const SizedBox hXxl = SizedBox(height: xxl);

  static const SizedBox wXs = SizedBox(width: xs);
  static const SizedBox wSm = SizedBox(width: sm);
  static const SizedBox wMd = SizedBox(width: md);
  static const SizedBox wLg = SizedBox(width: lg);
}

/// Corner radii. Cards are generous, controls are compact.
abstract final class AppRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 28;

  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius sheet = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
  static const BorderRadius control = BorderRadius.all(Radius.circular(md));
  static const BorderRadius pill = BorderRadius.all(Radius.circular(999));

  static const BorderRadius button = BorderRadius.all(Radius.circular(md));
}

/// Motion tokens. Durations are intentionally short: the app should feel
/// immediate, not animated for its own sake.
abstract final class AppMotionTokens {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration normal = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 380);

  static const Curve standard = Cubic(0.2, 0, 0, 1);
  static const Curve emphasized = Cubic(0.2, 0, 0, 1.2);
  static const Curve exit = Cubic(0.4, 0, 1, 1);
}

/// Layout constants that are not part of the spacing scale.
abstract final class AppLayout {
  static const double maxContentWidth = 720;
  static const double destinationPanelMaxHeight = 430;
  static const double searchOverlayMaxHeight = 320;
  static const double mapPreviewHeight = 220;
}
