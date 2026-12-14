import 'package:flutter/material.dart';
import '../widgets/app_snackbar.dart';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class SnackbarUtils {
  static void showError(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    AppSnackbar.showError(
      context,
      message,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showSuccess(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    AppSnackbar.showSuccess(
      context,
      message,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}
