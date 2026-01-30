import 'dart:collection';

class PathMetrics {
  final Map<String, int> _hbOk = HashMap();
  final Map<String, int> _hbFail = HashMap();
  final Map<String, int> _verifyCount = HashMap();
  final Map<String, int> _verifyTotalMs = HashMap();

  void recordHeartbeatSuccess(String? path) {
    final k = path ?? 'unknown';
    _hbOk[k] = (_hbOk[k] ?? 0) + 1;
  }

  void recordHeartbeatFailure(String? path) {
    final k = path ?? 'unknown';
    _hbFail[k] = (_hbFail[k] ?? 0) + 1;
  }

  void recordVerifyMs(String? path, int ms) {
    final k = path ?? 'unknown';
    _verifyCount[k] = (_verifyCount[k] ?? 0) + 1;
    _verifyTotalMs[k] = (_verifyTotalMs[k] ?? 0) + ms;
  }

  Map<String, dynamic> snapshot() {
    final avg = <String, double>{};
    for (final k in _verifyCount.keys) {
      final c = _verifyCount[k] ?? 0;
      final t = _verifyTotalMs[k] ?? 0;
      avg[k] = c > 0 ? t / c : 0.0;
    }
    return {
      'hbOk': Map<String, int>.from(_hbOk),
      'hbFail': Map<String, int>.from(_hbFail),
      'verifyAvgMs': avg,
    };
  }
}

final pathMetrics = PathMetrics();
