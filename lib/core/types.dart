import 'dart:math';

// Availability (after Human I/O): available = free, little effort;
// slightlyAffected = engaged/constrained, easy to pause/resume or overcome;
// affected = inconvenient, takes effort;
// unavailable = cannot be used without substantial change.
enum Availability { available, slightlyAffected, affected, unavailable }

enum LayoutMode { full, reduced, essential }

enum MotionClass { still, walking, running, other }

class ChannelState {
  const ChannelState({
    this.hands = Availability.available,
    this.vision = Availability.available,
    this.hearing = Availability.available,
  });
  final Availability hands, vision, hearing;
}

class TaskDemand {
  const TaskDemand(this.hands, this.vision)
    : assert(hands >= 0 && hands <= 2),
      assert(vision >= 0 && vision <= 2);
  final int hands, vision;
  static const menu = TaskDemand(1, 1),
      item = TaskDemand(1, 1),
      cart = TaskDemand(2, 1),
      confirmation = TaskDemand(0, 1);
  @override
  String toString() => '($hands,$vision)';
}

LayoutMode decideMode(ChannelState state, TaskDemand demand) {
  int eff(Availability a, int d) => (a.index + d - 1).clamp(0, 3);
  final worst = max(
    eff(state.hands, demand.hands),
    eff(state.vision, demand.vision),
  );
  return worst >= 3
      ? LayoutMode.essential
      : worst == 2
      ? LayoutMode.reduced
      : LayoutMode.full;
}

Availability worst(Availability a, Availability b) =>
    Availability.values[max(a.index, b.index)];
