import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/snackbar_utils.dart';

import '../router/app_router.dart';

final GlobalKey<OverlayState> appGlobalOverlayKey = GlobalKey<OverlayState>();

enum SnackbarType { error, success }

class _AppSnackbarOverlay extends StatefulWidget {
  final String message;
  final SnackbarType type;
  final Duration duration;
  final VoidCallback onDismiss;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _AppSnackbarOverlay({
    required this.message,
    required this.type,
    required this.duration,
    required this.onDismiss,
    this.actionLabel,
    this.onAction,
  });

  @override
  State<_AppSnackbarOverlay> createState() => _AppSnackbarOverlayState();
}

class _AppSnackbarOverlayState extends State<_AppSnackbarOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  late final AnimationController _progressController;
  late final Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      reverseDuration: const Duration(milliseconds: 280),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1.8),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInCubic,
    ));

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
        reverseCurve: Curves.easeOut,
      ),
    );

    _progressController = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _progressAnimation =
        Tween<double>(begin: 1.0, end: 0.0).animate(_progressController);

    _entryController.forward().then((_) {
      if (!mounted) return;
      _progressController.forward().then((_) {
        if (mounted) _dismiss();
      });
    });
  }

  Future<void> _dismiss() async {
    if (!mounted) return;
    _progressController.stop();
    await _entryController.reverse();
    widget.onDismiss();
  }

  Color get _color =>
      widget.type == SnackbarType.error ? AppColors.danger : AppColors.success;

  IconData get _icon => widget.type == SnackbarType.error
      ? Icons.error_outline_rounded
      : Icons.check_circle_outline_rounded;

  @override
  void dispose() {
    _entryController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 24,
      left: 20,
      right: 20,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            color: Colors.transparent,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _color, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: _color.withOpacity(0.22),
                    blurRadius: 24,
                    spreadRadius: 0,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(_icon, color: _color, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.message,
                            style: AppTypography.textSm.copyWith(
                              color: AppColors.white,
                              fontWeight: AppTypography.fontMedium,
                              height: 1.4,
                            ),
                          ),
                        ),
                        if (widget.actionLabel != null && widget.onAction != null) ...[
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () {
                              _dismiss();
                              widget.onAction!();
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                                side: BorderSide(color: _color.withOpacity(0.5)),
                              ),
                            ),
                            child: Text(
                              widget.actionLabel!,
                              style: AppTypography.textXs.copyWith(
                                color: _color,
                                fontWeight: AppTypography.fontBold,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _dismiss,
                          child: const Icon(
                            Icons.close,
                            color: AppColors.textMuted,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _progressAnimation,
                    builder: (context, _) {
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          return Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Container(
                              height: 3,
                              width: constraints.maxWidth * _progressAnimation.value,
                              decoration: BoxDecoration(
                                color: _color,
                                borderRadius: const BorderRadius.only(
                                  bottomRight: Radius.circular(2),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppSnackbar {
  static OverlayEntry? _currentEntry;

  static void showError(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _show(context, message, SnackbarType.error, duration, actionLabel, onAction);
  }

  static void showSuccess(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _show(context, message, SnackbarType.success, duration, actionLabel, onAction);
  }

  static void _show(
    BuildContext context,
    String message,
    SnackbarType type,
    Duration duration,
    String? actionLabel,
    VoidCallback? onAction,
  ) {
    if (_currentEntry != null && _currentEntry!.mounted) {
      _currentEntry!.remove();
    }
    _currentEntry = null;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _AppSnackbarOverlay(
        message: message,
        type: type,
        duration: duration,
        actionLabel: actionLabel,
        onAction: onAction,
        onDismiss: () {
          if (entry.mounted) {
            entry.remove();
          }
          if (_currentEntry == entry) {
            _currentEntry = null;
          }
        },
      ),
    );

    _currentEntry = entry;
    final overlay = appGlobalOverlayKey.currentState;
    if (overlay != null) {
      overlay.insert(entry);
    } else {
      Overlay.of(context, rootOverlay: true).insert(entry);
    }
  }
}
