import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/onboarding_prefs.dart';
import 'package:weather_app/presentation/screens/location_gate_screen.dart';
import 'package:weather_app/presentation/widgets/primary_button.dart';

// Accent used for the highlighted part of each title and the feature icons.
const Color _accent = Color(0xFF9D7BF0);

// Page background — a single dark navy that matches the illustrations' own dark
// edges, so the hero images blend in instead of looking like stacked panels.
const Color _bg = Color(0xFF16132C);

/// One feature shown in the three-up row at the bottom of a slide.
class _Feature {
  final IconData icon;
  final String title;
  final String desc;

  /// When set, this short label (e.g. "°C/°F") is shown instead of [icon].
  final String? iconLabel;

  const _Feature(this.icon, this.title, this.desc, {this.iconLabel});
}

/// One onboarding slide: a bundled 3D illustration plus a two-tone title, a
/// subtitle, and three feature callouts. The title is split so [titleAccent]
/// renders in the accent colour.
class _OnbPage {
  final String image;
  final String titlePrefix;
  final String titleAccent;
  final String titleSuffix;
  final String subtitle;
  final List<_Feature> features;

  /// Page 1's illustration is a full-scene composition (dark sky + ground), so
  /// it's used as the full-screen background with the text overlaid. The others
  /// are phone close-ups — overlaying text on them would collide with the phone
  /// UI baked into the image — so they show in the upper area with text below.
  final bool fullBg;

  /// The reference design separates the feature callouts with hairline
  /// dividers only on some slides.
  final bool showDividers;

  const _OnbPage({
    required this.image,
    required this.titlePrefix,
    required this.titleAccent,
    required this.subtitle,
    required this.features,
    this.titleSuffix = '',
    this.fullBg = false,
    this.showDividers = false,
  });
}

const List<_OnbPage> _pages = [
  _OnbPage(
    image: 'assets/onboarding/1.jpeg',
    fullBg: true,
    titlePrefix: 'Everything You Need for ',
    titleAccent: 'Perfect Comfort',
    subtitle: 'Accurate weather outside.\nSmart comfort inside.',
    features: [
      _Feature(
        Icons.wb_cloudy_rounded,
        'Live Weather',
        'Real-time local conditions',
      ),
      _Feature(
        Icons.thermostat_rounded,
        'Indoor Comfort',
        'Smart temperature estimation',
      ),
      _Feature(
        Icons.notifications_none_rounded,
        'Stay Updated',
        'Alerts and insights that matter',
      ),
    ],
  ),
  _OnbPage(
    image: 'assets/onboarding/3.jpeg',
    showDividers: true,
    titlePrefix: 'Live Weather, Right ',
    titleAccent: 'Where You Are',
    subtitle:
        'Real-time updates for your exact location.\n'
        'Stay prepared, every hour.',
    features: [
      _Feature(
        Icons.location_on_outlined,
        'Local & Accurate',
        'Hyperlocal weather you can trust.',
      ),
      _Feature(
        Icons.schedule_rounded,
        'Hourly & 7-Day',
        'Detailed forecasts ahead of time.',
      ),
      _Feature(
        Icons.notifications_none_rounded,
        'Smart Alerts',
        'Get notified about what matters.',
      ),
    ],
  ),
  _OnbPage(
    image: 'assets/onboarding/4.jpeg',
    titlePrefix: 'Smart ',
    titleAccent: 'Comfort',
    titleSuffix: ' Inside Your Home',
    subtitle:
        'We calculate your indoor temperature based on real '
        'conditions in your space.',
    features: [
      _Feature(
        Icons.thermostat_rounded,
        'Accurate',
        'AI-powered indoor temperature estimation.',
      ),
      _Feature(
        Icons.home_outlined,
        'Personalized',
        'Customized for your room, sunlight and lifestyle.',
      ),
      _Feature(
        Icons.eco_outlined,
        'Energy Smart',
        'Helps you stay comfortable while saving energy.',
      ),
    ],
  ),
  _OnbPage(
    image: 'assets/onboarding/2.jpeg',
    showDividers: true,
    titlePrefix: 'Your World, ',
    titleAccent: 'Your Way',
    subtitle:
        'Track multiple cities, check air quality, UV index, wind '
        'and more.\nUse your preferred units anytime.',
    features: [
      _Feature(
        Icons.location_city_rounded,
        'Multiple Cities',
        'Save and switch between your favorite places.',
      ),
      _Feature(
        Icons.thermostat_auto_rounded,
        'Unit Preference',
        'Choose between °C and °F anytime.',
        iconLabel: '°C/°F',
      ),
      _Feature(
        Icons.insights_rounded,
        'Detailed Insights',
        'Air quality, UV index, wind speed, sunrise and more.',
      ),
    ],
  ),
];

/// First-launch feature tour, shown right after the splash. The location
/// permission is requested while the tour is on screen, and finishing routes
/// through the [LocationGateScreen], which enforces the permission and fetches
/// the weather before the room-temperature screen.
///
/// Layout contract: every slide always fits the screen — no scrolling and no
/// overflow at any phone size or text scale. The hero illustration absorbs the
/// leftover vertical space, and the text/feature blocks are wrapped in
/// scale-down [FittedBox]es capped to a fraction of the slide height, so on
/// very short screens the content shrinks proportionally instead of clipping.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _index = 0;
  bool _navigating = false; // guards against double-tapping "Get Started"

  bool get _isLast => _index == _pages.length - 1;

  // Note: the location permission is deliberately NOT requested here. The
  // request is triggered only by the "Grant Access" button on the location gate
  // that follows, so tapping it reliably shows the system permission dialog
  // (a silent pre-request here would spend the OS's limited prompts early and
  // could stop the dialog from ever appearing).

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(
        duration: AppDurations.fast,
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _finish() async {
    if (_navigating) return; // don't push a second route on a double-tap
    _navigating = true;
    await OnboardingPrefs.markSeen();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LocationGateScreen()),
    );
  }

  /// Full-screen background: page 1's illustration (with scrims so the status
  /// bar, title and features stay legible over it) or the solid dark for the
  /// phone-close-up pages.
  Widget _background() {
    final _OnbPage page = _pages[_index];
    if (!page.fullBg) {
      return const ColoredBox(key: ValueKey('bg-solid'), color: _bg);
    }
    // On short screens the feature row rides higher up the illustration, so
    // the bottom scrim scales with the screen (and darkens early) to keep the
    // callouts legible over the scene's floating cards. No top scrim: the
    // illustration's own sky runs to the screen edge, so tinting it with the
    // solid background colour would read as a mismatched band.
    final double screenH = MediaQuery.sizeOf(context).height;
    final double bottomScrimH = (screenH * 0.48).clamp(230.0, 460.0);
    return Stack(
      key: ValueKey(page.image),
      fit: StackFit.expand,
      children: [
        Image.asset(
          page.image,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (context, error, stackTrace) =>
              const ColoredBox(color: _bg),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: bottomScrimH,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, _bg.withValues(alpha: 0.85), _bg],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      // Cap accessibility text scaling on this screen: the tour must fit on one
      // screen without scrolling, and the FittedBox fallback below keeps even
      // the capped scale overflow-free.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Scaffold(
          backgroundColor: _bg,
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Full-bleed background, cross-faded on page change.
              AnimatedSwitcher(
                duration: AppDurations.medium,
                layoutBuilder: (currentChild, previousChildren) => Stack(
                  fit: StackFit.expand,
                  children: [...previousChildren, ?currentChild],
                ),
                child: _background(),
              ),
              // The pager is full-bleed: each slide's illustration runs to the
              // physical top of the screen (behind the status bar), so there
              // is no visible seam between the page background and the art.
              Column(
                children: [
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: _pages.length,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (context, i) => _OnbSlide(page: _pages[i]),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xxl,
                        AppSpacing.md,
                        AppSpacing.xxl,
                        AppSpacing.xxl,
                      ),
                      child: Column(
                        children: [
                          _Dots(count: _pages.length, index: _index),
                          const SizedBox(height: AppSpacing.xl),
                          PrimaryButton(
                            label: _isLast
                                ? AppStrings.onboardingGetStarted
                                : AppStrings.onboardingNext,
                            onPressed: _next,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              // Skip floats over the artwork — hidden on the last page where
              // the CTA takes over. A soft shadow keeps it readable over the
              // brighter regions of the illustrations. Positioned explicitly:
              // the enclosing Stack expands its non-positioned children, which
              // would otherwise stretch this row over the whole screen.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: SizedBox(
                    height: 38,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: AnimatedOpacity(
                        duration: AppDurations.fast,
                        opacity: _isLast ? 0.0 : 1.0,
                        child: TextButton(
                          onPressed: _isLast ? null : _finish,
                          child: Text(
                            AppStrings.onboardingSkip,
                            style: TextStyle(
                              color: AppColors.textWhite.withValues(alpha: 0.9),
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              shadows: const [
                                Shadow(
                                  color: Colors.black45,
                                  blurRadius: 8,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The content of a single onboarding slide. Page 1's design puts the title on
/// top with the full-scene illustration behind; the others put the illustration
/// in the upper area with the title below.
class _OnbSlide extends StatelessWidget {
  final _OnbPage page;
  const _OnbSlide({required this.page});

  /// Typography tracks the screen width so the titles wrap exactly like the
  /// reference design on narrow phones instead of spilling to extra lines.
  double _titleSize(double w) => (w * 0.082).clamp(22.0, 31.0);
  double _subtitleSize(double w) => (w * 0.040).clamp(12.5, 15.0);

  Widget _title(double width) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: page.titlePrefix),
        TextSpan(
          text: page.titleAccent,
          style: const TextStyle(color: _accent),
        ),
        TextSpan(text: page.titleSuffix),
      ],
    ),
    textAlign: TextAlign.center,
    style: TextStyle(
      color: AppColors.textWhite,
      fontSize: _titleSize(width),
      fontWeight: FontWeight.w800,
      height: 1.15,
      letterSpacing: 0.2,
    ),
  );

  Widget _subtitle(double width) => Text(
    page.subtitle,
    textAlign: TextAlign.center,
    style: TextStyle(
      color: AppColors.textWhite.withValues(alpha: 0.72),
      fontSize: _subtitleSize(width),
      height: 1.5,
    ),
  );

  /// Caps [child] at [maxHeight] and scales it down proportionally when its
  /// natural size would not fit — the guarantee that no screen size or text
  /// scale can produce an overflow.
  Widget _fitCap({
    required double maxHeight,
    required double width,
    required Widget child,
  }) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: maxHeight),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(width: width, child: child),
    ),
  );

  // Illustration for the phone-close-up pages: runs from the physical top of
  // the screen (no top fade — the artwork's own sky IS the top of the page, so
  // there is no seam to hide) and dissolves into the solid background at the
  // bottom where the text begins. Top-aligned so shrinking the region on short
  // screens crops the ground, not the phone mock-up at the illustration's top.
  Widget _hero() => ClipRect(
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          page.image,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
        ),
        const Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: 96,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, _bg],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double h = constraints.maxHeight;
        final double w = constraints.maxWidth;
        final double textWidth = w - AppSpacing.xxl * 2;

        if (page.fullBg) {
          // Page 1: the illustration is the page's full-screen background
          // (painted behind everything by the Scaffold). Title near the top
          // (below the status bar and the floating Skip row); features at the
          // bottom, with the scene showing through the middle. Every block is
          // height-bounded (14% inset + 32% title + 38% features + 10%
          // gradient lead-in + 12px < 100%), so the layout cannot overflow no
          // matter how short the screen is.
          final double topInset = (MediaQuery.paddingOf(context).top + 38)
              .clamp(0.0, h * 0.14)
              .toDouble();
          return Column(
            children: [
              SizedBox(height: topInset),
              _fitCap(
                maxHeight: h * 0.32,
                width: textWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _title(w),
                    const SizedBox(height: AppSpacing.sm),
                    _subtitle(w),
                  ],
                ),
              ),
              const Expanded(child: SizedBox.shrink()),
              // A gradient that travels with the feature block: on tall
              // screens it dissolves into the scene's dark ground, on short
              // screens it shades the illustration's floating cards so the
              // callout text stays legible.
              Container(
                width: double.infinity,
                padding: EdgeInsets.only(
                  top: (h * 0.10).clamp(24.0, 56.0),
                  bottom: AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      _bg.withValues(alpha: 0.55),
                      _bg.withValues(alpha: 0.95),
                    ],
                    stops: const [0.0, 0.4, 1.0],
                  ),
                ),
                child: _fitCap(
                  maxHeight: h * 0.38,
                  width: textWidth,
                  child: _FeatureRow(
                    features: page.features,
                    showDividers: page.showDividers,
                  ),
                ),
              ),
            ],
          );
        }

        // Pages 2–4: phone close-up in the upper area, text below. The hero
        // takes whatever height is left after the text block (never less than
        // 38% of the slide), so the slide always fits on one screen.
        return Column(
          children: [
            Expanded(
              child: SizedBox(width: double.infinity, child: _hero()),
            ),
            _fitCap(
              maxHeight: h * 0.62,
              width: textWidth,
              child: Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.lg,
                  bottom: AppSpacing.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _title(w),
                    const SizedBox(height: AppSpacing.md),
                    _subtitle(w),
                    const SizedBox(height: AppSpacing.xxl),
                    _FeatureRow(
                      features: page.features,
                      showDividers: page.showDividers,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Three feature callouts in a row, optionally separated by hairline dividers
/// (the reference design shows dividers only on some slides).
class _FeatureRow extends StatelessWidget {
  final List<_Feature> features;
  final bool showDividers;
  const _FeatureRow({required this.features, this.showDividers = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < features.length; i++) ...[
          if (i > 0 && showDividers)
            Container(
              width: 1,
              height: 44,
              margin: const EdgeInsets.only(top: 10),
              color: AppColors.textWhite.withValues(alpha: 0.12),
            ),
          Expanded(child: _FeatureItem(feature: features[i])),
        ],
      ],
    );
  }
}

class _FeatureItem extends StatelessWidget {
  final _Feature feature;
  const _FeatureItem({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Container(
            height: 54,
            width: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryPurple.withValues(alpha: 0.30),
              border: Border.all(
                color: AppColors.textWhite.withValues(alpha: 0.08),
              ),
            ),
            child: feature.iconLabel != null
                ? Text(
                    feature.iconLabel!,
                    style: const TextStyle(
                      color: Color(0xFFC9B8F5),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                : Icon(feature.icon, color: const Color(0xFFC9B8F5), size: 24),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            feature.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textWhite,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            feature.desc,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textWhite.withValues(alpha: 0.62),
              fontSize: 11.5,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated page indicator: the active page is a widened pill.
class _Dots extends StatelessWidget {
  final int count;
  final int index;
  const _Dots({required this.count, required this.index});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final bool active = i == index;
        return AnimatedContainer(
          duration: AppDurations.fast,
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 8,
          width: active ? 24 : 8,
          decoration: BoxDecoration(
            color: active
                ? _accent
                : AppColors.textWhite.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}
