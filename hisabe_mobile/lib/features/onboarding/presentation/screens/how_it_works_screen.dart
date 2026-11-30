import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/tutorial_step_data.dart';
import '../widgets/tutorial_mockup_widgets.dart';

class HowItWorksScreen extends ConsumerStatefulWidget {
  final int? initialStep;

  const HowItWorksScreen({
    super.key,
    this.initialStep,
  });

  @override
  ConsumerState<HowItWorksScreen> createState() => _HowItWorksScreenState();
}

class _HowItWorksScreenState extends ConsumerState<HowItWorksScreen> {
  // 0 = Introduction Page, 1..6 = Tutorial Steps
  late int _currentStep;
  final ScrollController _scrollController = ScrollController();

  static const String _storageKeyStep = 'how_to_use_step';
  static const String _storageKeyCompleted = 'how_to_use_completed';

  @override
  void initState() {
    super.initState();
    _currentStep = widget.initialStep ?? 0;
    if (widget.initialStep == null) {
      _loadSavedStep();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedStep() async {
    try {
      final tokenStorage = ref.read(tokenStorageProvider);
      final saved = await tokenStorage.read(_storageKeyStep);
      if (saved != null) {
        final stepInt = int.tryParse(saved);
        if (stepInt != null && stepInt >= 0 && stepInt <= TutorialData.steps.length) {
          // Keep at intro if completed or explicit, but user can resume
        }
      }
    } catch (_) {}
  }

  Future<void> _saveCurrentStep(int step) async {
    try {
      final tokenStorage = ref.read(tokenStorageProvider);
      await tokenStorage.write(_storageKeyStep, step.toString());
      if (step >= TutorialData.steps.length) {
        await tokenStorage.write(_storageKeyCompleted, 'true');
      }
    } catch (_) {}
  }

  void _goToStep(int step) {
    setState(() {
      _currentStep = step.clamp(0, TutorialData.steps.length);
    });
    _saveCurrentStep(_currentStep);
    _scrollToTop();
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _exitGuide() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF07110D) : const Color(0xFFF8FAF9);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: child,
            );
          },
          child: _currentStep == 0
              ? _buildIntroPage(context, isDark)
              : _buildStepPage(context, isDark, _currentStep),
        ),
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // PHASE 2: INTRODUCTION PAGE
  // ───────────────────────────────────────────────────────────────────────────
  Widget _buildIntroPage(BuildContext context, bool isDark) {
    final cardColor = isDark ? const Color(0xFF13261E) : Colors.white;
    final borderColor = isDark ? const Color(0xFF1F382D) : const Color(0xFFE2E8F0);
    final textPrimary = isDark ? const Color(0xFFF1F5F3) : const Color(0xFF0F172A);
    final textSecondary = isDark ? const Color(0xFF94A89E) : const Color(0xFF64748B);

    return Column(
      key: const ValueKey<int>(0),
      children: [
        // ── Top Navigation Bar ──────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              IconButton(
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: isDark ? Colors.white70 : const Color(0xFF0F172A),
                ),
                onPressed: _exitGuide,
                tooltip: 'Back',
              ),
              const Spacer(),
              TextButton(
                onPressed: _exitGuide,
                style: TextButton.styleFrom(
                  foregroundColor: isDark ? const Color(0xFF4ADE80) : const Color(0xFF0D5C3A),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Skip',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, size: 18),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Scrollable Body Content ─────────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Area with Title & Stylized Graphic
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 6),
                          Text(
                            'How to Use',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                              height: 1.1,
                            ),
                          ),
                          Text(
                            'HISABE',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF0D5C3A),
                              letterSpacing: 0.5,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Follow this guide to manage your money easily!',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: textSecondary,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Visual illustration representation
                    Expanded(
                      flex: 4,
                      child: Container(
                        height: 110,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF10B981).withValues(alpha: 0.12)
                              : const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFF10B981).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              top: 10,
                              right: 12,
                              child: Icon(
                                Icons.eco_rounded,
                                size: 38,
                                color: const Color(0xFF10B981).withValues(alpha: 0.3),
                              ),
                            ),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF0D5C3A),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.account_balance_wallet_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFD15C),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'HISABE ሒሳብ',
                                    style: TextStyle(
                                      color: Color(0xFF78350F),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ── A. OUR CORE PRINCIPLES ─────────────────────────────────
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_user_rounded,
                        color: Color(0xFF10B981),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Core Principles',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        Text(
                          'These are what make HISABE trusted and easy to use.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // 3 Core Principles Cards
                ...TutorialData.corePrinciples.map((principle) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? principle.iconColor.withValues(alpha: 0.2)
                                  : principle.iconBgColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              principle.icon,
                              color: principle.iconColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  principle.title,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  principle.description,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: textSecondary,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 20),

                // ── B. STEP-BY-STEP HOW TO USE GUIDE ─────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.format_list_numbered_rounded,
                        color: Color(0xFF10B981),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'How to Use — Steps',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                          Text(
                            'Tap any step to see details and interactive examples.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${TutorialData.steps.length} Steps',
                        style: const TextStyle(
                          color: Color(0xFF166534),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Stepper Cards with Vertical Connection Line
                ...TutorialData.steps.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final step = entry.value;
                  final isLast = idx == TutorialData.steps.length - 1;

                  return InkWell(
                    onTap: () => _goToStep(step.number),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Left Stepper Badge + Line
                          Column(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF0D5C3A),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '${step.number}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                              if (!isLast)
                                Container(
                                  width: 2,
                                  height: 48,
                                  color: isDark
                                      ? const Color(0xFF1F382D)
                                      : const Color(0xFFD1FAE5),
                                ),
                            ],
                          ),
                          const SizedBox(width: 12),

                          // Step Content Tile
                          Expanded(
                            child: Container(
                              margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: borderColor),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF10B981).withValues(alpha: 0.15)
                                          : const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      step.badgeIcon,
                                      color: const Color(0xFF0D5C3A),
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          step.title,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.bold,
                                            color: textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          step.subtitle,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: textSecondary,
                                            height: 1.3,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: textSecondary,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 28),

                // ── Action Buttons ──────────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0D5C3A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () => _goToStep(1),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.play_arrow_rounded, size: 20),
                        SizedBox(width: 6),
                        Text(
                          'Start Learning',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Center(
                  child: TextButton(
                    onPressed: _exitGuide,
                    style: TextButton.styleFrom(
                      foregroundColor: isDark ? const Color(0xFF4ADE80) : const Color(0xFF0D5C3A),
                    ),
                    child: const Text(
                      'I\'ll Explore Later',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // PHASE 3: FIVE INTERACTIVE TUTORIAL PAGES
  // ───────────────────────────────────────────────────────────────────────────
  Widget _buildStepPage(BuildContext context, bool isDark, int stepNumber) {
    final step = TutorialData.steps[stepNumber - 1];
    final cardColor = isDark ? const Color(0xFF13261E) : Colors.white;
    final borderColor = isDark ? const Color(0xFF1F382D) : const Color(0xFFE2E8F0);
    final textPrimary = isDark ? const Color(0xFFF1F5F3) : const Color(0xFF0F172A);
    final textSecondary = isDark ? const Color(0xFF94A89E) : const Color(0xFF64748B);

    return Column(
      key: ValueKey<int>(stepNumber),
      children: [
        // ── Top Header with Step Pill ───────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 16, 6),
          child: Row(
            children: [
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: borderColor),
                  ),
                  child: Icon(
                    Icons.arrow_back_rounded,
                    size: 18,
                    color: isDark ? Colors.white70 : const Color(0xFF0F172A),
                  ),
                ),
                onPressed: () {
                  if (_currentStep > 1) {
                    _goToStep(_currentStep - 1);
                  } else {
                    _goToStep(0);
                  }
                },
                tooltip: 'Back',
              ),
              const SizedBox(width: 6),
              Text(
                'How to Use HISABE',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$stepNumber/${TutorialData.steps.length}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white70 : const Color(0xFF334155),
                  ),
                ),
              ),
            ],
          ),
        ),

        // ── Horizontal Progress Stepper ─────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
          child: Row(
            children: List.generate(TutorialData.steps.length, (index) {
              final stepIdx = index + 1;
              final isCompleted = stepIdx < stepNumber;
              final isActive = stepIdx == stepNumber;

              return Expanded(
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => _goToStep(stepIdx),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isCompleted || isActive
                              ? const Color(0xFF0D5C3A)
                              : (isDark ? const Color(0xFF1F382D) : const Color(0xFFE2E8F0)),
                        ),
                        child: Center(
                          child: isCompleted
                              ? const Icon(Icons.check, size: 14, color: Colors.white)
                              : Text(
                                  '$stepIdx',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isActive
                                        ? Colors.white
                                        : (isDark ? Colors.white38 : const Color(0xFF64748B)),
                                  ),
                                ),
                        ),
                      ),
                    ),
                    if (index < TutorialData.steps.length - 1)
                      Expanded(
                        child: Container(
                          height: 2.5,
                          color: isCompleted
                              ? const Color(0xFF0D5C3A)
                              : (isDark ? const Color(0xFF1F382D) : const Color(0xFFE2E8F0)),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
        ),

        // ── Scrollable Body Content ─────────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Step Pill Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(step.badgeIcon, size: 14, color: const Color(0xFF0D5C3A)),
                      const SizedBox(width: 6),
                      Text(
                        step.badgeText,
                        style: const TextStyle(
                          color: Color(0xFF0D5C3A),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Step Title & Subtitle
                Text(
                  step.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  step.subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),

                // ── Real Illustration / Phone Mockup ─────────────────────────
                _buildMockupForStep(stepNumber),

                const SizedBox(height: 20),

                // ── Instructions List Container ──────────────────────────────
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderColor),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: const BoxDecoration(
                              color: Color(0xFF0D5C3A),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 13,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Follow These Steps:',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Numbered Steps
                      ...step.instructions.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final item = entry.value;
                        final isLast = idx == step.instructions.length - 1;

                        return Padding(
                          padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF0D5C3A),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '${item.stepNumber}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.description,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: textSecondary,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (item.actionIcon != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF10B981).withValues(alpha: 0.15)
                                        : const Color(0xFFDCFCE7),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    item.actionIcon,
                                    size: 15,
                                    color: const Color(0xFF0D5C3A),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // ── Helpful Tip Card ─────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF13261E)
                        : const Color(0xFFEBFDF5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF1F382D)
                          : const Color(0xFFA7F3D0),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: const Icon(
                          Icons.lightbulb_rounded,
                          color: Color(0xFFD97706),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Tip',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0D5C3A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              step.tip,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? const Color(0xFF94A89E) : const Color(0xFF1E3A8A).withValues(alpha: 0.8),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ── Try Feature Directly in HISABE ───────────────────────────
                InkWell(
                  onTap: () {
                    if (step.tryActionRoute.isEmpty) return;
                    final authState = ref.read(authNotifierProvider);
                    if (authState.status != AuthStatus.authenticated) {
                      showDialog(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: const Row(
                            children: [
                              Icon(
                                Icons.account_circle_outlined,
                                color: Color(0xFF0D5C3A),
                              ),
                              SizedBox(width: 8),
                              Text('Account Required'),
                            ],
                          ),
                          content: Text(
                            'Please create an account or sign in first to try "${step.tryActionLabel}" in HISABE.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(dialogContext);
                                context.go('/sign-in');
                              },
                              child: const Text('Sign In'),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0D5C3A),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () {
                                Navigator.pop(dialogContext);
                                context.go('/sign-up');
                              },
                              child: const Text('Create Account'),
                            ),
                          ],
                        ),
                      );
                      return;
                    }
                    // Use context.go() only for StatefulShellRoute branches (/home);
                    // use context.push() for all other routes so Back returns to this guide.
                    if (step.tryActionRoute == '/home') {
                      context.go('/home');
                    } else {
                      context.push(step.tryActionRoute);
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.open_in_new_rounded,
                          size: 15,
                          color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF0D5C3A),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Try it in HISABE: ${step.tryActionLabel}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF0D5C3A),
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // ── Bottom Navigation Buttons (Previous / Next / Finish) ───────
                Row(
                  children: [
                    // Previous Button
                    Expanded(
                      flex: 4,
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: textPrimary,
                            side: BorderSide(color: borderColor, width: 1.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            if (_currentStep > 1) {
                              _goToStep(_currentStep - 1);
                            } else {
                              _goToStep(0);
                            }
                          },
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.arrow_back_rounded, size: 16),
                              SizedBox(width: 6),
                              Text(
                                'Previous',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Next / Finish Button
                    Expanded(
                      flex: 6,
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0D5C3A),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          onPressed: () {
                            if (stepNumber < TutorialData.steps.length) {
                              _goToStep(stepNumber + 1);
                            } else {
                              // Finish guide
                              _saveCurrentStep(TutorialData.steps.length);
                              _exitGuide();
                            }
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (stepNumber == TutorialData.steps.length) ...[
                                const Icon(Icons.check, size: 18),
                                const SizedBox(width: 6),
                                const Text(
                                  'Finish Guide',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ] else ...[
                                const Text(
                                  'Next Step',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.arrow_forward_rounded, size: 16),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                if (stepNumber == TutorialData.steps.length) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: _exitGuide,
                      style: TextButton.styleFrom(
                        foregroundColor: isDark ? const Color(0xFF4ADE80) : const Color(0xFF0D5C3A),
                      ),
                      child: const Text(
                        'Or Explore HISABE',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMockupForStep(int stepNumber) {
    switch (stepNumber) {
      case 1:
        return const Step1AccountsMockup();
      case 2:
        return const Step2TransactionMockup();
      case 3:
        return const Step3BankSmsMockup();
      case 4:
        return const Step4BudgetsSavingsMockup();
      case 5:
        return const Step5DebtsLoansMockup();
      case 6:
        return const Step6OverviewMockup();
      default:
        return const Step1AccountsMockup();
    }
  }
}
