import 'dart:async';
import 'package:flutter/material.dart';
import 'core/config.dart';
import 'core/types.dart';
import 'core/tokens.dart';
import 'context/adaptation_controller.dart';
import 'data/cart_state.dart';
import 'data/menu.dart';
import 'logging/event_log.dart';
import 'logging/tap_tracker.dart';
import 'logging/file_store.dart';
import 'sensing/runtime.dart';
import 'study/session.dart';

enum AppPage { menu, item, cart, confirmation }

class AppModel extends ChangeNotifier {
  AppModel({Cfg? config}) : cfg = config ?? Cfg() {
    adapt = AdaptationController(cfg, log)..initialize();
    taps = TapTracker(cfg, log);
    sensors = SensorRuntime(cfg, adapt, log, store);
    study = StudySession(cart, adapt, log, store);
    study.addListener(notifyListeners);
    sensors.onSnapshot = study.sensor;
    sensors.addListener(notifyListeners);
    store.addListener(notifyListeners);
    log.metadata = () => {
      ...study.metadata,
      'screen': page.name,
      'layout_mode': adapt.mode.name,
      'hands': adapt.channels.hands.name,
      'vision': adapt.channels.vision.name,
    };
    adapt.addListener(notifyListeners);
    cart.addListener(notifyListeners);
    noteController.addListener(() {
      if (cart.note != noteController.text) cart.setNote(noteController.text);
    });
    enter(AppPage.menu);
  }
  final Cfg cfg;
  final EventLog log = EventLog();
  final CartState cart = CartState();
  final FileStore store = FileStore();
  late final SensorRuntime sensors;
  late final StudySession study;
  final TextEditingController noteController = TextEditingController();
  final TextEditingController promoController = TextEditingController();
  late final AdaptationController adapt;
  late final TapTracker taps;
  AppPage page = AppPage.menu;
  MenuItem selected = menuItems.first;
  String search = '', category = 'All';
  bool showAll = false;
  List<int> featured = [1, 3, 9, 12];
  Timer? _undoTimer;
  int undoRemaining = 0;
  Tokens get tokens => Tokens(
    adapt.mode,
    enlargement: adapt.enlargement,
    vision: adapt.channels.vision,
  );
  void enter(AppPage p) {
    page = p;
    adapt.demand = [
      TaskDemand.menu,
      TaskDemand.item,
      TaskDemand.cart,
      TaskDemand.confirmation,
    ][p.index];
    adapt.refresh();
    log.record('screen_enter');
    notifyListeners();
  }

  void openItem(MenuItem item) {
    selected = item;
    enter(AppPage.item);
  }

  void addItem() {
    cart.add(selected.id);
    enter(AppPage.menu);
  }

  void setNote(String note) {
    noteController.text = note;
  }

  void resetCart() {
    cart.reset();
    noteController.clear();
    promoController.clear();
    showAll = false;
    search = '';
    category = 'All';
  }

  void placeOrder() {
    if (cart.lines.isEmpty) return;
    cart.place();
    log.record('order_placed', detail: orderDetail());
    undoRemaining = cfg.i('undoOrderSeconds');
    _undoTimer?.cancel();
    _undoTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      undoRemaining--;
      if (undoRemaining <= 0) t.cancel();
      notifyListeners();
    });
    enter(AppPage.confirmation);
  }

  Map<String, Object> orderDetail() => {
    'lines': cart.lines.map((k, v) => MapEntry('$k', v)),
    'note': cart.note,
    'address': cart.address,
    'payment': cart.payment,
    'total': cart.total,
  };
  void undoOrder() {
    if (undoRemaining <= 0) return;
    _undoTimer?.cancel();
    undoRemaining = 0;
    cart.undo();
    noteController.text = cart.note;
    log.record('order_undo');
    enter(AppPage.cart);
  }

  void done() {
    _undoTimer?.cancel();
    if (study.stage == StudyStage.running) {
      taps.flush();
      study.endTask();
      return;
    }
    resetCart();
    enter(AppPage.menu);
  }

  void changed() => notifyListeners();
  void beginCondition() {
    if (study.stage != StudyStage.briefing) return;
    taps.flush();
    resetCart();
    featured = study.task.featured;
    // Formal trials use fresh real-sensor evidence, never a demo simulation.
    sensors.manual.reset();
    sensors.resetInference();
    study.startCondition();
    enter(AppPage.menu);
  }

  Future<void> startServices() async {
    await store.init();
    await sensors.start();
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    study.dispose();
    sensors.dispose();
    store.dispose();
    taps.dispose();
    adapt.dispose();
    cart.dispose();
    noteController.dispose();
    promoController.dispose();
    super.dispose();
  }
}
