// The reading asks render objects what only their parents and Flutter itself ask: to paint, and
// what they tell accessibility.
// ignore_for_file: invalid_use_of_protected_member

import 'package:flutter/rendering.dart';

import '../drawing/affine.dart';
import '../tree/wireframe.dart';
import 'frame.dart';
import 'reading_context.dart';
import 'widget_scan.dart';

/// Check boxes, switches, sliders and progress indicators.
extension Controls on ReadingContext {
  /// Whether [child] holds a whole input that is no control by itself, so that an ignore marker
  /// holds for all of it (specs/platforms/flutter.md, Markers, rule 4). The widgets say it, and
  /// for a range slider with another class name its shape does: one render object with nothing
  /// inside it that has a place of its own for accessibility and says nothing about itself.
  bool isWholeInput(RenderObject child, WidgetFacts? facts) {
    if (facts?.wholeInput ?? false) {
      return true;
    }
    bool holds = false;
    child.visitChildren((RenderObject _) => holds = true);
    if (holds) {
      return false;
    }
    final SemanticsConfiguration config = SemanticsConfiguration();
    try {
      child.describeSemanticsConfiguration(config);
    } catch (_) {
      return false;
    }
    return config.isSemanticBoundary && !config.hasBeenAnnotated;
  }

  /// Makes [next] a control when its render object tells accessibility it is one (rules 41 to
  /// 44; specs/platforms/flutter.md, Controls). Gives back what is kept of a progress
  /// indicator.
  Still? readControl(RenderObject child, Frame next) {
    final SemanticsConfiguration config = SemanticsConfiguration();
    try {
      child.describeSemanticsConfiguration(config);
    } catch (_) {
      return null;
    }
    if (!config.hasBeenAnnotated) {
      return null;
    }
    final Map<String, Object?> props = <String, Object?>{};
    String? type;
    if (config.isChecked != null) {
      type = config.isInMutuallyExclusiveGroup
          ? WireframeType.radio
          : WireframeType.checkbox;
      // A state that is neither on nor off is recorded as off.
      props['checked'] =
          config.isChecked == true && config.isCheckStateMixed != true;
    } else if (config.isToggled != null) {
      type = WireframeType.toggle;
      props['checked'] = config.isToggled == true;
    } else if (config.isSlider) {
      type = WireframeType.slider;
      final double? value = _part(config.value) ?? _own(child);
      if (value != null) {
        props['value'] = tidy2(value);
        props['min'] = 0;
        props['max'] = 1;
      }
    } else if (config.role == SemanticsRole.progressBar ||
        config.role == SemanticsRole.loadingSpinner) {
      type = WireframeType.progress;
      final double? value =
          _part(config.value) ??
          _between(config.value, config.minValue, config.maxValue);
      if (value != null && config.role == SemanticsRole.progressBar) {
        props['value'] = tidy2(value);
      }
      final double longer = next.size.longestSide;
      props['shape'] =
          longer > 0 &&
              (next.size.width - next.size.height).abs() <= longer * 0.25
          ? 'circular'
          : 'linear';
    }
    if (type == null) {
      return null;
    }
    if (config.isEnabled == false) {
      props['disabled'] = true;
    }
    next.type = type;
    next.props = props;
    next.force = true;
    next.inControl = true;
    if (type != WireframeType.progress) {
      return null;
    }
    final Object? value = props['value'];
    final Still? still = reader.stills[child];
    if (still == null || still.value != value || still.size != next.size) {
      return reader.stills[child] = Still(
        <Wireframe>[],
        value,
        next.size,
        reader.now,
      );
    }
    return still;
  }

  /// Whether a progress indicator is read again now: when it appears, and once more a second
  /// later.
  bool isDue(Still still, Frame next) {
    if (still.firstAt == reader.now && still.children.isEmpty) {
      return true;
    }
    if (!still.second && reader.now - still.firstAt >= 1000) {
      still.second = true;
      return true;
    }
    return still.children.isEmpty && !still.second;
  }

  /// A part from 0 to 1 that a control says as a text, such as `50%`.
  static double? _part(String text) {
    final RegExpMatch? match = RegExp(
      r'^\s*(\d+(?:[.,]\d+)?)\s*%\s*$',
    ).firstMatch(text);
    if (match == null) {
      return null;
    }
    final double? percent = double.tryParse(
      match.group(1)!.replaceAll(',', '.'),
    );
    return percent == null ? null : (percent / 100).clamp(0, 1).toDouble();
  }

  /// A part from 0 to 1 that a control says as a number between two others.
  static double? _between(String value, String? least, String? most) {
    final double? number = double.tryParse(value.trim());
    final double? low = least == null ? null : double.tryParse(least.trim());
    final double? high = most == null ? null : double.tryParse(most.trim());
    if (number == null || low == null || high == null || high <= low) {
      return null;
    }
    return ((number - low) / (high - low)).clamp(0, 1).toDouble();
  }

  /// The value of a slider that keeps it as a part from 0 to 1, where it tells accessibility
  /// something else.
  static double? _own(RenderObject child) {
    try {
      final dynamic slider = child;
      // ignore: avoid_dynamic_calls
      final Object? value = slider.value;
      return value is double && value >= 0 && value <= 1 ? value : null;
    } catch (_) {
      return null;
    }
  }
}
