// Pure-Dart port of `bpmn-js-token-simulation/lib/simulator/ScopeTraits.js`.

/// Bit-flags characterizing the lifecycle traits of a simulated [TokenScope].
abstract final class ScopeTraits {
  static const int activated = 1;
  static const int running = 1 << 1;
  static const int ending = 1 << 2;
  static const int ended = 1 << 3;
  static const int destroyed = 1 << 4;
  static const int failed = 1 << 5;
  static const int terminated = 1 << 6;
  static const int canceled = 1 << 7;
  static const int completed = 1 << 8;
  static const int compensable = 1 << 9;

  static const int active = activated | running | ending;
  static const int notDead = activated | ended;
}
