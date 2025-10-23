import 'dart:async';

class RateController<T> {
  RateController({
    required this.window,
  }) : _controller = StreamController<List<T>>.broadcast();

  final Duration window;
  final StreamController<List<T>> _controller;
  final List<T> _buffer = <T>[];
  Timer? _timer;

  Stream<List<T>> get stream => _controller.stream;

  void add(T value) {
    _buffer.add(value);
    _ensureTimer();
  }

  void addAll(Iterable<T> values) {
    _buffer.addAll(values);
    _ensureTimer();
  }

  void _ensureTimer() {
    _timer ??= Timer(window, _flush);
  }

  void _flush() {
    if (_buffer.isEmpty) {
      _timer = null;
      return;
    }
    _controller.add(List<T>.unmodifiable(_buffer));
    _buffer.clear();
    _timer = null;
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _controller.close();
  }
}
