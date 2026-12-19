import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

/// The durations and staggers of every animation, and what each becomes
/// when the system asks for less motion (AC-M4, AC-M5).
///
/// [of] is the only place that reads the system flags (G-U8). A component
/// takes its durations from the instance it returns and branches on
/// [reduced] where a duration is not enough: a spring, a flight, a loop.
enum AppMotion {
  /// Full motion.
  standard(
    reduced: false,
    fast: Duration(milliseconds: 100),
    quick: Duration(milliseconds: 150),
    base: Duration(milliseconds: 250),
    emphasis: Duration(milliseconds: 400),
    slow: Duration(milliseconds: 600),
    pulse: Duration(milliseconds: 900),
    rowStagger: Duration(milliseconds: 30),
    blockStagger: Duration(milliseconds: 60),
    statStagger: Duration(milliseconds: 40),
  ),

  /// Reduced motion: an entrance is a fade of 150 ms, what was drawn over
  /// time appears at rest, nothing is staggered and nothing pulses.
  lessMotion(
    reduced: true,
    fast: Duration(milliseconds: 100),
    quick: Duration(milliseconds: 150),
    base: Duration(milliseconds: 150),
    emphasis: Duration(milliseconds: 150),
    slow: Duration.zero,
    pulse: Duration.zero,
    rowStagger: Duration.zero,
    blockStagger: Duration.zero,
    statStagger: Duration.zero,
  );

  new({
    required this.reduced,
    required this.fast,
    required this.quick,
    required this.base,
    required this.emphasis,
    required this.slow,
    required this.pulse,
    required this.rowStagger,
    required this.blockStagger,
    required this.statStagger,
  });

  /// The longest that any sequence may last, loaders aside.
  static const longest = Duration(milliseconds: 900);

  /// The most rows that enter one after another: the rest land together.
  static const rowStaggerCap = 8;

  /// How far, in logical pixels, a small entrance rises.
  static const double rise = 12;

  /// How small an image starts when it arrives, before it grows to its
  /// size.
  static const double arrival = 0.6;

  /// How long a placeholder stays hidden: a load shorter than this never
  /// shows one.
  static const hold = Duration(milliseconds: 150);

  /// How long a loading label waits before it shows. It belongs to a
  /// loader, so it is not bound by [longest].
  static const patience = Duration(seconds: 1);

  /// One turn of a spinner. A loader, so it keeps turning under reduced
  /// motion.
  static const spin = Duration(milliseconds: 700);

  /// A block that shakes its head after a retry that failed again.
  static const shake = Duration(milliseconds: 300);

  /// The motion that the system asks for.
  ///
  /// Each system has its own flag: Android the one that removes animations,
  /// iOS the one that reduces motion, and the Web sets both.
  static AppMotion of(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
          MediaQuery.reduceMotionOf(context)
      ? lessMotion
      : standard;

  /// Whether the system asked for less motion.
  final bool reduced;

  /// Pointer over, press.
  final Duration fast;

  /// Exits and cross-fades.
  final Duration quick;

  /// Small entrances.
  final Duration base;

  /// The flight of a sprite, the flood of color, a change of pane.
  final Duration emphasis;

  /// Stats.
  final Duration slow;

  /// One way of the pulse of a placeholder.
  final Duration pulse;

  /// Between the rows of the first screenful, up to [rowStaggerCap].
  final Duration rowStagger;

  /// Between the blocks of a detail or of a state.
  final Duration blockStagger;

  /// Between stats.
  final Duration statStagger;
}

/// The curves of every animation.
abstract final class AppCurves {
  /// Entrances: fast first, then a long settle.
  static const Curve enter = Easing.emphasizedDecelerate;

  /// Exits: they leave accelerating.
  static const Curve exit = Easing.emphasizedAccelerate;

  /// Something that moves from one place to another on screen.
  static const Curve move = Easing.standard;

  /// A small overshoot: a sprite that has just arrived.
  static const Curve pop = Curves.easeOutBack;

  /// A tone that rises and falls: the pulse of a placeholder, a dot that
  /// lights up.
  static const Curve pulse = Curves.easeInOut;

  /// A figure that counts up to its value: fast first, slow at the end.
  static const Curve count = Curves.easeOutCubic;

  /// The way into a press, before a spring brings it back.
  static const Curve press = Curves.easeOut;

  /// A cross-fade under reduced motion, at an even pace.
  static const Curve fade = Curves.linear;
}

/// The springs of every animation.
abstract final class AppSprings {
  /// The release of a press: quick, with almost no bounce.
  static const SpringDescription press = Springs.standardFastSpatial;

  /// Something that lands: bars, the radar, the artwork.
  static const SpringDescription settle = Springs.expressiveDefaultSpatial;

  /// How long [settle] takes to come to rest.
  static const settleDuration = Duration(milliseconds: 500);

  /// [settle] as a curve over [settleDuration], for an animation that
  /// starts after a delay and so cannot run on the spring itself.
  static const Curve settleCurve = _SpringCurve(settle, settleDuration);
}

/// A spring sampled as a curve: from 0 it lands on 1, past it on the way
/// when the spring bounces.
class _SpringCurve extends Curve {
  const new(this._spring, this._duration);

  final SpringDescription _spring;
  final Duration _duration;

  @override
  double transformInternal(double t) => SpringSimulation(
    _spring,
    0,
    1,
    0,
  ).x(t * _duration.inMicroseconds / Duration.microsecondsPerSecond);
}
