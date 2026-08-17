import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../di/locale_provider.dart';

class StepIndicator extends ConsumerStatefulWidget {
  final int currentStep; // 1-indexed
  final List<String> stepTitles;

  const StepIndicator({
    super.key, 
    required this.currentStep,
    this.stepTitles = const ['auth.step1Title', 'auth.step2Title', 'auth.step3Title'],
  });

  @override
  ConsumerState<StepIndicator> createState() => _StepIndicatorState();
}

class _StepIndicatorState extends ConsumerState<StepIndicator> {
  late ScrollController _scrollController;
  final double _itemWidth = 100.0;
  final double _dividerWidth = 40.0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentStep();
    });
  }

  @override
  void didUpdateWidget(StepIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentStep != widget.currentStep) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToCurrentStep();
      });
    }
  }

  void _scrollToCurrentStep() {
    if (!_scrollController.hasClients) return;
    final screenWidth = MediaQuery.of(context).size.width;
    final index = widget.currentStep - 1;
    
    // Calculate the center position of the current item
    final itemCenter = (index * (_itemWidth + _dividerWidth)) + (_itemWidth / 2);
    final targetOffset = itemCenter - (screenWidth / 2);
    
    // Clamp the offset so it doesn't overscroll
    final clampedOffset = targetOffset.clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );

    _scrollController.animateTo(
      clampedOffset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider); // Rebuild when language changes

    List<Widget> children = [];
    for (int i = 0; i < widget.stepTitles.length; i++) {
      children.add(_buildStep(context, i + 1, widget.stepTitles[i]));
      if (i < widget.stepTitles.length - 1) {
        children.add(_buildDivider());
      }
    }

    return SingleChildScrollView(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      // Add padding to ensure the first and last items can be centered if needed
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.of(context).size.width / 2 - (_itemWidth / 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildStep(BuildContext context, int stepNumber, String titleKey) {
    final isActive = stepNumber == widget.currentStep;
    final isCompleted = stepNumber < widget.currentStep;

    final circleColor = isActive || isCompleted ? AppColors.brand : Colors.transparent;
    final circleBorderColor = isActive || isCompleted ? AppColors.brand : AppColors.cardBorder;
    final textColor = isActive || isCompleted ? AppColors.pageBg : AppColors.textMuted;
    final titleColor = isActive || isCompleted ? AppColors.brand : AppColors.textMuted;

    return SizedBox(
      width: _itemWidth,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: circleColor,
              shape: BoxShape.circle,
              border: Border.all(color: circleBorderColor, width: 1.5),
            ),
            alignment: Alignment.center,
            child: Text(
              stepNumber.toString(),
              style: AppTypography.textSm.copyWith(
                color: textColor,
                fontWeight: AppTypography.fontBold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: AppTypography.textXs.copyWith(
              color: titleColor,
            ),
            textAlign: TextAlign.center,
            child: Text(tr(titleKey)),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: _dividerWidth,
      padding: const EdgeInsets.only(top: 15.0),
      child: Container(
        height: 2,
        color: AppColors.borderSubtle,
      ),
    );
  }
}
