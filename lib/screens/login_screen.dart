import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/api_exception.dart';
import '../state/vms_state.dart';
import '../theme/app_colors.dart';
import '../widgets/labeled_form_field.dart';
import '../widgets/primary_button.dart';

/// Stark Group VMS Login Screen.
///
/// Features:
/// - Full-screen responsive fleet background visual blended smoothly across viewports
/// - Liquid frosted glass authentication card (`BackdropFilter` + specular rim + translucent fill)
/// - Multi-breakpoint responsive layout (mobile, tablet, desktop, and short landscape viewports)
/// - Clean Email/Username and Password fields with inline validation
class LoginScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;

  const LoginScreen({
    super.key,
    required this.onLoginSuccess,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const String _bgDesktopAssetPath = 'asset/fleet_white_bg_extended.jpeg';
  static const String _bgMobileAssetPath = 'asset/fleet_white_bg_mobile.jpeg';

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _generalError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleSignIn() async {
    setState(() {
      _generalError = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    final vmsState = VmsScope.of(context);
    try {
      await vmsState.login(
        _emailController.text.trim(),
        _passwordController.text,
      );

      if (!mounted) return;
      widget.onLoginSuccess();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _generalError = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _generalError =
            'Failed to connect to backend server. Please verify the service is running.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          final isSmallMobile = width < 420;
          final isMobile = width < 640;
          final isTablet = width >= 640 && width < 1024;
          final isShortViewport = height < 600;
          final isLandscapeOrWide = width >= 700 || width > height;

          final cardMaxWidth = isMobile ? 410.0 : (isTablet ? 440.0 : 460.0);
          final cardRadius = isMobile ? 20.0 : 24.0;
          final outerHorizontalPadding = isSmallMobile ? 14.0 : (isMobile ? 20.0 : 32.0);
          final outerVerticalPadding = isShortViewport ? 16.0 : (isMobile ? 24.0 : 36.0);
          final cardPadding = EdgeInsets.symmetric(
            horizontal: isSmallMobile ? 20.0 : (isMobile ? 26.0 : 36.0),
            vertical: isShortViewport ? 22.0 : (isMobile ? 28.0 : 36.0),
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. Studio white-to-ice backdrop matching the fleet artwork
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFF2F6FB),
                      AppColors.white,
                      Color(0xFFF8FAFC),
                    ],
                    stops: [0.0, 0.48, 1.0],
                  ),
                ),
              ),

              // 2. Full-bleed responsive fleet vehicle background image
              Positioned.fill(
                child: Image.asset(
                  isLandscapeOrWide ? _bgDesktopAssetPath : _bgMobileAssetPath,
                  fit: BoxFit.cover,
                  alignment: isLandscapeOrWide
                      ? const Alignment(0, 0.25)
                      : const Alignment(0, 0.08),
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),

              // 3. Soft ambient veil to keep outer edges harmonized across ultra-wide/tall screens
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: isMobile ? 0.95 : 0.85,
                      colors: [
                        Colors.white.withValues(alpha: 0.04),
                        const Color(0xFFEAF2FA).withValues(alpha: 0.22),
                      ],
                    ),
                  ),
                ),
              ),

              // 4. Centered, scrollable liquid frosted glass login form
              SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: outerHorizontalPadding,
                    vertical: outerVerticalPadding,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (height -
                              MediaQuery.paddingOf(context).vertical -
                              outerVerticalPadding * 2)
                          .clamp(0.0, double.infinity),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: cardMaxWidth),
                        child: _buildLiquidGlassCard(
                          radius: cardRadius,
                          padding: cardPadding,
                          isCompact: isSmallMobile || isShortViewport,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLiquidGlassCard({
    required double radius,
    required EdgeInsets padding,
    required bool isCompact,
  }) {
    final iconSize = isCompact ? 46.0 : 54.0;
    final titleSize = isCompact ? 20.0 : 23.0;
    final headerSpacing = isCompact ? 14.0 : 18.0;
    final sectionSpacing = isCompact ? 20.0 : 26.0;
    final fieldSpacing = isCompact ? 14.0 : 18.0;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: const Color(0x261F4E79),
          width: 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A0F172A),
            blurRadius: 34,
            spreadRadius: -4,
            offset: Offset(0, 16),
          ),
          BoxShadow(
            color: Color(0x0F1F4E79),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 11, sigmaY: 11),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.48),
                  const Color(0xFFEDF5FD).withValues(alpha: 0.24),
                  Colors.white.withValues(alpha: 0.42),
                ],
                stops: const [0.0, 0.52, 1.0],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.88),
                width: 1.4,
              ),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Brand Icon & Header
                  Center(
                    child: Container(
                      width: iconSize,
                      height: iconSize,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.deepBlue,
                            Color(0xFF2B6CB0),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(isCompact ? 12 : 14),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x331F4E79),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.local_shipping_rounded,
                        color: AppColors.white,
                        size: isCompact ? 26 : 30,
                      ),
                    ),
                  ),
                  SizedBox(height: headerSpacing),
                  Text(
                    'Stark Group VMS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: titleSize,
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepBlue,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Vehicle Management System Portal',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: isCompact ? 12.5 : 13.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.charcoal.withValues(alpha: 0.78),
                    ),
                  ),
                  SizedBox(height: sectionSpacing),

                  // Inline General Error Banner if present
                  if (_generalError != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.redBackground.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.redBorder, width: 1),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.red,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _generalError!,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: fieldSpacing),
                  ],

                  // Email / Username field with translucent frosted surface
                  LabeledFormField(
                    label: 'Email or Username',
                    isRequired: true,
                    controller: _emailController,
                    hintText: 'Enter your email or username',
                    keyboardType: TextInputType.emailAddress,
                    fillColor: Colors.white.withValues(alpha: 0.64),
                    borderColor: const Color(0x3B1F4E79),
                    prefixIcon: const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.charcoalSecondary,
                      size: 20,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Email or username is required';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: fieldSpacing),

                  // Password field with translucent frosted surface
                  LabeledFormField(
                    label: 'Password',
                    isRequired: true,
                    controller: _passwordController,
                    hintText: 'Enter your account password',
                    obscureText: _obscurePassword,
                    fillColor: Colors.white.withValues(alpha: 0.64),
                    borderColor: const Color(0x3B1F4E79),
                    prefixIcon: const Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.charcoalSecondary,
                      size: 20,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.charcoalSecondary,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Password is required';
                      }
                      if (value.length < 4) {
                        return 'Password must be at least 4 characters';
                      }
                      return null;
                    },
                    onFieldSubmitted: (_) => _handleSignIn(),
                  ),
                  SizedBox(height: isCompact ? 20 : 26),

                  // Primary Sign In Button in Corporate Blue (#5B9BD5)
                  PrimaryButton(
                    label: 'Sign In to VMS',
                    isLoading: _isLoading,
                    height: isCompact ? 42 : 44,
                    onPressed: _handleSignIn,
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
