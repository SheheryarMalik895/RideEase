import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';

class Onboarding1 extends StatefulWidget {
  const Onboarding1({Key? key}) : super(key: key);

  @override
  State<Onboarding1> createState() => _Onboarding1State();
}

class _Onboarding1State extends State<Onboarding1>
    with SingleTickerProviderStateMixin {
  late AnimationController _orbitController;

  @override
  void initState() {
    super.initState();
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _orbitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isWide = size.width > 700;

    return Scaffold(
      backgroundColor: const Color(0xFF06090E),
      body: Stack(
        children: [
          // 1. Ambient Cyber Neon Background Glows
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF00F0FF).withOpacity(0.08),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00F0FF).withOpacity(0.15),
                    blurRadius: 160,
                    spreadRadius: 60,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 100,
            left: -80,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF00E5FF).withOpacity(0.05),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00E5FF).withOpacity(0.12),
                    blurRadius: 140,
                    spreadRadius: 40,
                  ),
                ],
              ),
            ),
          ),

          SafeArea(
            child: isWide ? _buildLandscapeLayout() : _buildPortraitLayout(),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MOBILE / PORTRAIT LAYOUT
  // ==========================================
  Widget _buildPortraitLayout() {
    return Column(
      children: [
        // Top Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: _buildHeader(),
        ),

        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),

                // Hero Artwork with Cyber Orbit & Hologram Badge
                _buildHeroVisual(height: 250),

                const SizedBox(height: 24),

                // Headline
                _buildHeadline(),

                const SizedBox(height: 12),

                // Subtitle
                _buildSubtitle(),

                const SizedBox(height: 28),

                // Page Indicator (Active Cyan Pill + Inactive Dots)
                Center(child: _buildPageIndicator()),

                const SizedBox(height: 20),

                // Continue Button
                _buildContinueButton(),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // WIDE / LANDSCAPE LAYOUT (Matches Phone Frame In Screenshot)
  // ==========================================
  Widget _buildLandscapeLayout() {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 1050),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Left side: Text & Actions
                  Expanded(
                    flex: 5,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeadline(),
                        const SizedBox(height: 16),
                        _buildSubtitle(),
                        const SizedBox(height: 28),
                        _buildPageIndicator(),
                        const SizedBox(height: 24),
                        _buildContinueButton(maxWidth: 340),
                      ],
                    ),
                  ),
                  const SizedBox(width: 32),
                  // Right side: Cyber EV Artwork & Orbital Hologram
                  Expanded(
                    flex: 6,
                    child: _buildHeroVisual(height: 380),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // SHARED UI COMPONENTS
  // ==========================================

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Brand Badge & Name
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF00F0FF), Color(0xFF00B4D8)],
                ),
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00F0FF).withOpacity(0.4),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: const Text(
                "RE",
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              "RideEase",
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),

        // Skip Button
        TextButton(
          onPressed: () => Get.offNamed(AppRoutes.login),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Skip",
                style: TextStyle(
                  color: Color(0xFF8E9BAE),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(width: 4),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: Color(0xFF8E9BAE),
                size: 13,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeadline() {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        colors: [Color(0xFF00F0FF), Color(0xFF67E8F9), Colors.white],
        stops: [0.0, 0.45, 1.0],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bounds),
      child: const Text(
        "Experience the Future\nof Transport",
        style: TextStyle(
          color: Colors.white,
          fontSize: 30,
          fontWeight: FontWeight.w900,
          height: 1.18,
          letterSpacing: -0.6,
        ),
      ),
    );
  }

  Widget _buildSubtitle() {
    return RichText(
      text: const TextSpan(
        style: TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 15,
          height: 1.5,
        ),
        children: [
          TextSpan(
            text: "Fast, Fair & Electric.\n",
            style: TextStyle(
              color: Color(0xFF22D3EE),
              fontWeight: FontWeight.w700,
            ),
          ),
          TextSpan(
            text:
                "Book verified electric & executive rides at transparent upfront fares.",
          ),
        ],
      ),
    );
  }

  Widget _buildHeroVisual({required double height}) {
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Cyber Artwork (Tesla EV + Scooter + Cityscape)
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              'assets/images/onboard1.png',
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Image.asset(
                  'assets/images/car.png',
                  height: height,
                  fit: BoxFit.contain,
                  errorBuilder: (c, e, s) => Container(
                    height: height,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.electric_car_rounded,
                        color: Color(0xFF00F0FF),
                        size: 70,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Glowing Subtle Vignette Overlay
          Container(
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  const Color(0xFF06090E).withOpacity(0.55),
                ],
              ),
            ),
          ),

          // Holographic Rotating Orbit with RE Badge
          Positioned(
            top: 20,
            left: 30,
            child: RotationTransition(
              turns: _orbitController,
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF00F0FF).withOpacity(0.7),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00F0FF).withOpacity(0.35),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF06090E).withOpacity(0.85),
                      border: Border.all(
                        color: const Color(0xFF22D3EE).withOpacity(0.4),
                      ),
                    ),
                    child: const Center(
                      child: Text(
                        "RE",
                        style: TextStyle(
                          color: Color(0xFF00F0FF),
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Floating "100% Verified" Badge
          Positioned(
            right: 20,
            top: 25,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF06090E).withOpacity(0.85),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF00F0FF).withOpacity(0.5),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00F0FF).withOpacity(0.25),
                    blurRadius: 14,
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_rounded,
                    color: Color(0xFF00F0FF),
                    size: 14,
                  ),
                  SizedBox(width: 5),
                  Text(
                    "100% Verified",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 8,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF00F0FF), Color(0xFF00B4D8)],
            ),
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00F0FF).withOpacity(0.5),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: Color(0xFF1E293B),
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }

  Widget _buildContinueButton({double? maxWidth}) {
    final button = GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.onboard2),
      child: Container(
        height: 54,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            colors: [
              Color(0xFF0E7490),
              Color(0xFF0891B2),
              Color(0xFF06B6D4),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: const Color(0xFF38BDF8).withOpacity(0.6),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF06B6D4).withOpacity(0.35),
              blurRadius: 24,
              offset: const Offset(0, 6),
              spreadRadius: 1,
            ),
          ],
        ),
        child: const Center(
          child: Text(
            "CONTINUE",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ),
    );

    if (maxWidth != null) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: button,
      );
    }
    return button;
  }
}
