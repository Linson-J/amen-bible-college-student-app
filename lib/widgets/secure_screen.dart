import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Wrap money screens: sets Android FLAG_SECURE while shown (no-op elsewhere).
class SecureScreen extends StatefulWidget {
  final Widget child;
  const SecureScreen({super.key, required this.child});
  @override
  State<SecureScreen> createState() => _SecureScreenState();
}

class _SecureScreenState extends State<SecureScreen> {
  static const _ch = MethodChannel('amen/secure');
  static int _count = 0;

  static Future<void> _set(bool on) async {
    try {
      await _ch.invokeMethod('setSecure', on);
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    if (_count++ == 0) _set(true);
  }

  @override
  void dispose() {
    if (--_count == 0) _set(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
