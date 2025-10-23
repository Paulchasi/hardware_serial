import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:hardware_serial/data/controllers/rate_controller.dart';

void main() {
  test('RateController batches events within window', () async {
    final controller = RateController<int>(window: const Duration(milliseconds: 50));
    addTearDown(controller.dispose);
    final completer = Completer<List<int>>();
    controller.stream.listen((event) {
      if (!completer.isCompleted) {
        completer.complete(event);
      }
    });
    controller.add(1);
    controller.add(2);
    final batch = await completer.future.timeout(const Duration(seconds: 1));
    expect(batch, <int>[1, 2]);
  });
}
