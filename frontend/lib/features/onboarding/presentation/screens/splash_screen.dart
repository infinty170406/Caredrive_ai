import 'dart:async';
import 'dart:math' as math;
import 'package:caredrive_ai/l10n/app_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../vision_test/presentation/providers/test_history_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;
  late AnimationController _progressController;
  late Animation<double> _progressAnimation;
  bool _didNavigate = false;
  ProviderSubscription<UserProfileState>? _profileSubscription;
  Timer? _fallbackTimer;
  Timer? _authDelayTimer;

  @override
  void initState() {
    super.initState();
    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.45, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.6, 1.0, curve: Curves.easeInOut),
      ),
    );

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _progressAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.linear),
    );
    _progressController.repeat();

    _mainController.forward();

    // IMMEDIATE synchronous check BEFORE setting up listener
    // Handles case where profile is already loaded before listener registration
    final initialProfileState = ref.read(userProfileProvider);
    if (!initialProfileState.isLoading) {
      debugPrint('[CareDrive][Splash] Profile already loaded at init (hasProfile=${initialProfileState.hasProfile})');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_didNavigate) {
          _navigateBasedOnProfile(initialProfileState);
        }
      });
    }

    // Set up listener for state changes (loading -> loaded/empty)
    _profileSubscription = ref.listenManual<UserProfileState>(
      userProfileProvider,
      (previous, next) {
        if (_didNavigate || !mounted) return;

        debugPrint('[CareDrive][Splash] Profile state changed: loading=${next.isLoading}, hasProfile=${next.hasProfile}, isEmpty=${next.isEmpty}');

        if (!next.isLoading) {
          _navigateBasedOnProfile(next);
        }
      },
      fireImmediately: false, // We already did immediate check above
    );

    _mainController.forward();

    // Fallback navigation with timeout - only if listener doesn't fire
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduleNavigationFallback();
    });
  }

  void _navigateBasedOnProfile(UserProfileState profileState) {
    if (_didNavigate || !mounted) return;
    
    if (profileState.hasProfile) {
      _navigateToDashboard(profileState.profile!);
    } else {
      _checkFirebaseAuthAndNavigate();
    }
  }

  Future<void> _navigateToDashboard(UserProfile profile) async {
    if (_didNavigate || !mounted) return;
    _didNavigate = true;
    var effectiveProfile = profile;
    try {
      final liveRole = await FirestoreService().fetchLiveUserRole(
        email: profile.email,
      );
      if (liveRole != null && liveRole != profile.role) {
        effectiveProfile = profile.copyWith(role: liveRole);
        ref
            .read(userProfileProvider.notifier)
            .setProfile(effectiveProfile);
      }
    } catch (e) {
      debugPrint('[CareDrive][Splash] Live role sync skipped: $e');
    }
    if (!mounted) return;
    final targetRoute = effectiveProfile.isAdmin ? '/admin' : '/dashboard';
    debugPrint('[CareDrive][Splash] Profile found, navigating to $targetRoute (role=${effectiveProfile.role})');
    if (!effectiveProfile.isAdmin) {
      unawaited(ref.read(testHistoryProvider.notifier).loadFromFirestore(email: effectiveProfile.email));
    }
    context.go(targetRoute);
  }

  void _navigateToOnboarding() {
    if (_didNavigate || !mounted) return;
    _didNavigate = true;
    debugPrint('[CareDrive][Splash] No profile, navigating to /onboarding');
    context.go('/onboarding');
  }

  Future<void> _checkFirebaseAuthAndNavigate() async {
    if (_didNavigate || !mounted) return;
    
    final fbUser =
        Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;
    if (fbUser != null) {
      debugPrint('[CareDrive][Splash] Firebase user detected but no local profile - waiting for potential restoration');
      _authDelayTimer?.cancel();
      _authDelayTimer = Timer(const Duration(seconds: 2), () async {
        if (!mounted || _didNavigate) return;

        // Re-check profile after potential restoration
        final currentProfile = ref.read(userProfileProvider);
        _navigateBasedOnProfile(currentProfile);
      });
    } else {
      debugPrint('[CareDrive][Splash] No Firebase user, no local profile, navigating to /onboarding');
      _navigateToOnboarding();
    }
  }

  void _scheduleNavigationFallback() {
    if (_didNavigate || !mounted) return;
    
    final profileState = ref.read(userProfileProvider);
    
    // If already resolved, navigate immediately
    if (!profileState.isLoading) {
      _navigateBasedOnProfile(profileState);
      return;
    }

    // Still loading - set a maximum wait timeout
    debugPrint('[CareDrive][Splash] Profile still loading, setting max wait timeout (5s)');
    _fallbackTimer?.cancel();
    _fallbackTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted || _didNavigate) return;
      final currentProfile = ref.read(userProfileProvider);
      debugPrint('[CareDrive][Splash] Fallback timer fired: loading=${currentProfile.isLoading}, hasProfile=${currentProfile.hasProfile}');
      _navigateBasedOnProfile(currentProfile);
    });
  }

  @override
  void dispose() {
    _profileSubscription?.close();
    _fallbackTimer?.cancel();
    _authDelayTimer?.cancel();
    _mainController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF061A34),
              Color(0xFF082548),
              Color(0xFF0F3E76),
              Color(0xFF1565C0),
            ],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Ambient glowing background circle
            Positioned(
              child: AnimatedBuilder(
                animation: _mainController,
                builder: (context, child) {
                  return Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.mainGreen.withValues(alpha: 0.12 * _fadeAnimation.value),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.mainBlue.withValues(alpha: 0.25 * _fadeAnimation.value),
                          blurRadius: 90,
                          spreadRadius: 30,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            // Main Animated Content
            AnimatedBuilder(
              animation: _mainController,
              builder: (context, child) {
                return FadeTransition(
                  opacity: _fadeAnimation,
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Animated Logo Frame
                        ScaleTransition(
                          scale: _pulseAnimation,
                          child: Container(
                            width: 175,
                            height: 175,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 30,
                                  offset: const Offset(0, 10),
                                ),
                                BoxShadow(
                                  color: AppColors.mainGreen.withValues(alpha: 0.5),
                                  blurRadius: 26,
                                  spreadRadius: 4,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/logo.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Title
                        Text(
                          AppLocalizations.of(context)!.caredriveIa,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 2.5,
                            shadows: [
                              Shadow(
                                color: Colors.black38,
                                offset: Offset(0, 4),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Subtitle (centered)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                          ),
                          child: Text(
                            AppLocalizations.of(context)!.evaluationVisuelleMedicaleDuPermis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFE2ECF8),
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),

                        const SizedBox(height: 50),

                        // Sleek Loading Indicator
                        SizedBox(
                          width: math.min(screenWidth * 0.45, 360.0),
                          child: Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: AnimatedBuilder(
                                  animation: _progressAnimation,
                                  builder: (context, child) {
                                    return LinearProgressIndicator(
                                      value: _progressAnimation.value,
                                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.mainGreen),
                                      backgroundColor: Colors.white.withValues(alpha: 0.15),
                                      minHeight: 4,
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                AppLocalizations.of(context)!.chargementDuModuleIa,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
