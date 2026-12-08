import 'package:flutter/material.dart';
import '../../../core/config/app_constants.dart';

class SplashBrandContent extends StatelessWidget {
  final double logoOpacity;
  final double logoScale;
  final double brandTextOpacity;
  final double brandTextSlide;
  final bool showWaitIndicator;
  final bool hasError;
  final VoidCallback onRetry;

  const SplashBrandContent({
    super.key,
    required this.logoOpacity,
    required this.logoScale,
    required this.brandTextOpacity,
    required this.brandTextSlide,
    required this.showWaitIndicator,
    required this.hasError,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final shortestSide = constraints.biggest.shortestSide;
        final isTabletOrDesktop = shortestSide >= 600;
        final isCompactHeight = constraints.maxHeight < 500;

        final double emblemReserveSize = isCompactHeight
            ? 96.0
            : isTabletOrDesktop
            ? (shortestSide * 0.22).clamp(130.0, 180.0)
            : (shortestSide * 0.32).clamp(112.0, 148.0);

        final double wordmarkSize = isCompactHeight
            ? 22.0
            : (isTabletOrDesktop ? 36.0 : 30.0);
        final double taglineSize = isCompactHeight
            ? 11.5
            : (isTabletOrDesktop ? 15.0 : 13.5);

        return SafeArea(
          child: CustomScrollView(
            physics: const ClampingScrollPhysics(),
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 28.0,
                    vertical: isCompactHeight ? 12.0 : 24.0,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(height: 16),

                      // Center Brand Unit: Reserved stage for the 3D Glassmorphic Emblem + Typography
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            label: 'UniversTree Official Emblem',
                            child: SizedBox(
                              width: emblemReserveSize,
                              height: emblemReserveSize,
                            ),
                          ),
                          SizedBox(height: isCompactHeight ? 14 : 26),
                          Semantics(
                            header: true,
                            label:
                            'UniversTree. Connecting Institutions. Empowering Futures.',
                            child: Opacity(
                              opacity: brandTextOpacity.clamp(0.0, 1.0),
                              child: Transform.translate(
                                offset: Offset(0, (1.0 - brandTextSlide) * 16.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'UniversTree',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: wordmarkSize,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.6,
                                        color: Colors.white,
                                        height: 1.15,
                                        shadows: [
                                          Shadow(
                                            color: const Color(0xFF66D9E8)
                                                .withValues(alpha: 0.35),
                                            blurRadius: 18,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    ConstrainedBox(
                                      constraints:
                                      const BoxConstraints(maxWidth: 420),
                                      child: Text(
                                        'Connecting Institutions. Empowering Futures.',
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: taglineSize,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 0.55,
                                          height: 1.4,
                                          color: const Color(0xFF8BA7FF)
                                              .withValues(alpha: 0.92),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Bottom Status Area: Error Retry or Restrained Wait Indicator + Version
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: isCompactHeight ? 44 : 56,
                            child: Center(
                              child: _buildFooterStatus(),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'v${AppConstants.appVersion}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                              color: Colors.white.withValues(alpha: 0.32),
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
        );
      },
    );
  }

  Widget _buildFooterStatus() {
    if (hasError) {
      return OutlinedButton.icon(
        onPressed: onRetry,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFF8BA7FF), width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: const Icon(
          Icons.refresh_rounded,
          size: 18,
          color: Color(0xFF66D9E8),
        ),
        label: const Text(
          'Retry Connection',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      );
    }

    if (showWaitIndicator) {
      return const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2.0,
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF66D9E8)),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}