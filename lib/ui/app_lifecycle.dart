import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_model.dart';
import '../logging/event_log.dart';

class AppLifecycle extends StatefulWidget {
  const AppLifecycle({super.key, required this.child});
  final Widget child;
  @override
  State<AppLifecycle> createState() => _AppLifecycleState();
}

class _AppLifecycleState extends State<AppLifecycle>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final a = context.read<AppModel>();
    if (state == AppLifecycleState.resumed && a.store.directory != null) {
      a.log.record('app_resume');
      unawaited(a.sensors.start());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      a.log.record('app_pause');
      a.taps.flush();
      unawaited(a.sensors.stop(interrupted: true));
      unawaited(a.store.flush());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = context.read<AppModel>();
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) {
        a.adapt.pointerDown(e.pointer);
        a.taps.down(e.pointer, Point(e.position.dx, e.position.dy));
      },
      onPointerMove: (e) =>
          a.taps.move(e.pointer, Point(e.position.dx, e.position.dy)),
      onPointerUp: (e) {
        a.taps.up(e.pointer, Point(e.position.dx, e.position.dy));
        a.adapt.pointerUp(e.pointer);
      },
      onPointerCancel: (e) {
        a.taps.up(
          e.pointer,
          Point(e.position.dx, e.position.dy),
          cancelled: true,
        );
        a.adapt.pointerUp(e.pointer);
      },
      child: widget.child,
    );
  }
}
