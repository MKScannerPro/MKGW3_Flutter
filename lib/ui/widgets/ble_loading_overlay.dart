import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mkgw3_flutter/ble/mkgw3_ble_client.dart';

/// Global loading visibility controller.
/// Uses an app-level overlay instead of [showDialog], so page navigation
/// cannot leave a stale dialog route on the navigator stack.
final class BleLoadingController {
  BleLoadingController._();

  static final instance = BleLoadingController._();

  final ValueNotifier<int> depth = ValueNotifier(0);

  bool get isVisible => depth.value > 0;

  void show() {
    _mutateDepth(1);
  }

  void hide() {
    _mutateDepth(-1);
  }

  void forceHide() {
    _setDepth(0);
  }

  void _mutateDepth(int delta) {
    void apply() {
      final next = depth.value + delta;
      depth.value = next < 0 ? 0 : next;
    }

    // Calling show/hide from initState (or mid-build) would notify
    // ValueListenableBuilder during build — defer until the frame ends.
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle ||
        phase == SchedulerPhase.postFrameCallbacks) {
      apply();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => apply());
    }
  }

  void _setDepth(int value) {
    void apply() => depth.value = value;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle ||
        phase == SchedulerPhase.postFrameCallbacks) {
      apply();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => apply());
    }
  }
}

/// Wraps the app content and paints the shared loading overlay on top.
class BleLoadingHost extends StatelessWidget {
  const BleLoadingHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        ValueListenableBuilder<int>(
          valueListenable: BleLoadingController.instance.depth,
          builder: (context, depth, _) {
            if (depth <= 0) {
              return const SizedBox.shrink();
            }
            return AbsorbPointer(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.45),
                child: Center(
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const CupertinoActivityIndicator(radius: 14),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Shows the shared loading overlay.
void showBleLoading(BuildContext context) {
  BleLoadingController.instance.show();
}

void hideBleLoading(BuildContext context) {
  BleLoadingController.instance.hide();
}

void forceHideBleLoading() {
  BleLoadingController.instance.forceHide();
}

void showProtocolTimeoutToast(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text('Request timed out'),
    ),
  );
}

/// Runs [task] while the loading overlay is visible.
Future<T> runWithBleLoading<T>(
  BuildContext context,
  Future<T> Function() task, {
  bool showOverlay = true,
}) async {
  if (showOverlay) {
    showBleLoading(context);
  }
  try {
    return await task();
  } on Mkgw3BleTimeoutException {
    if (context.mounted) {
      showProtocolTimeoutToast(context);
    }
    rethrow;
  } on TimeoutException {
    if (context.mounted) {
      showProtocolTimeoutToast(context);
    }
    rethrow;
  } finally {
    if (showOverlay) {
      hideBleLoading(context);
    }
  }
}
