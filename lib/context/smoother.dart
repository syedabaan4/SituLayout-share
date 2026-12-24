import '../core/config.dart';
import '../core/types.dart';

class ChannelSmoother {
  ChannelSmoother(this.cfg);
  final Cfg cfg;
  final List<Availability> history = [];
  Availability current = Availability.available;
  Availability add(Availability prediction) {
    history.add(prediction);
    while (history.length > cfg.i('smoothWindow')) {
      history.removeAt(0);
    }
    for (final level in Availability.values.reversed) {
      if (level.index > current.index &&
          history.where((p) => p == level).length >= cfg.i('majorityNeeded')) {
        current = level;
        return current;
      }
    }
    final exit = cfg.i('exitStablePredictions');
    if (history.length >= exit &&
        history.skip(history.length - exit).every((p) => p == prediction) &&
        prediction.index < current.index) {
      current = prediction;
    }
    return current;
  }
}
