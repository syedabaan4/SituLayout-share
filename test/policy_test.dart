import 'package:flutter_test/flutter_test.dart';
import 'package:situ_layout/core/types.dart';

void main() {
  const demands = [
    TaskDemand.menu,
    TaskDemand.item,
    TaskDemand.cart,
    TaskDemand.confirmation,
  ];
  test('specified seated, walking, glare and running mappings', () {
    List<LayoutMode> modes(ChannelState s) =>
        demands.map((d) => decideMode(s, d)).toList();
    expect(modes(const ChannelState()), List.filled(4, LayoutMode.full));
    expect(
      modes(
        const ChannelState(
          hands: Availability.affected,
          vision: Availability.slightlyAffected,
        ),
      ),
      [
        LayoutMode.reduced,
        LayoutMode.reduced,
        LayoutMode.essential,
        LayoutMode.full,
      ],
    );
    expect(
      modes(const ChannelState(vision: Availability.affected)),
      List.filled(4, LayoutMode.reduced),
    );
    expect(
      modes(const ChannelState(hands: Availability.unavailable)).take(3),
      List.filled(3, LayoutMode.essential),
    );
  });
  test('exhaustive 4x4 for every demand using explicit expected matrices', () {
    const full = LayoutMode.full,
        reduced = LayoutMode.reduced,
        essential = LayoutMode.essential;
    const menu = [
      [full, full, reduced, essential],
      [full, full, reduced, essential],
      [reduced, reduced, reduced, essential],
      [essential, essential, essential, essential],
    ];
    const cart = [
      [full, full, reduced, essential],
      [reduced, reduced, reduced, essential],
      [essential, essential, essential, essential],
      [essential, essential, essential, essential],
    ];
    const confirmation = [
      [full, full, reduced, essential],
      [full, full, reduced, essential],
      [full, full, reduced, essential],
      [reduced, reduced, reduced, essential],
    ];
    final expected = [menu, menu, cart, confirmation];
    for (var d = 0; d < 4; d++) {
      for (final h in Availability.values) {
        for (final v in Availability.values) {
          expect(
            decideMode(ChannelState(hands: h, vision: v), demands[d]),
            expected[d][h.index][v.index],
          );
        }
      }
    }
  });
}
