import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../providers/auto_backup_provider.dart';

/// Makes the automatic backup, if one is due, once the first screen is visible
/// and whenever the app returns to the foreground.
class AutoBackupWatcher extends StatefulWidget {
  const AutoBackupWatcher({super.key, required this.child});

  final Widget child;

  @override
  State<AutoBackupWatcher> createState() => _AutoBackupWatcherState();
}

class _AutoBackupWatcherState extends State<AutoBackupWatcher>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  void _check() {
    if (mounted) context.read<AutoBackupProvider>().backUpIfDue();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
