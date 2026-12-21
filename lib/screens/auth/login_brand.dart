import '../../widgets/illustration.dart';

/// One slide of the login page's right-hand carousel.
class LoginSlide {
  const LoginSlide(this.art, this.title, this.message);
  final HrmsIllustration art;
  final String title;
  final String message;
}

/// Everything product-specific on the shared login page.
///
/// The login page itself is product-agnostic: the same screen will front
/// every Impacgo product . Adding a
/// product means adding one preset here and registering it in [_presets];
/// the page picks it up from `--dart-define=APP_PRODUCT=key` (default
/// `hrms`). Unknown keys fall back to [hrms].
class LoginBrand {
  const LoginBrand({
    required this.productName,
    required this.slides,
    this.company = 'Impacgo',
    this.helpText = 'Trouble signing in? Contact your administrator to reset your access.',
  });

  /// Shown as "to access [productName]" under the "Sign in" heading.
  final String productName;

  /// Footer copyright holder.
  final String company;

  final String helpText;

  /// Right-hand carousel (at least one).
  final List<LoginSlide> slides;

  static const plan = LoginBrand(
    productName: 'Impacgo Plan',
    helpText: 'Trouble signing in? Contact your planning administrator. Demo: use any email and password.',
    slides: [
      LoginSlide(
        HrmsIllustration.loginHero,
        'Plan supply and demand together',
        'Forecast demand, run MRP, firm the master schedule and balance capacity from one workspace.',
      ),
      LoginSlide(
        HrmsIllustration.onboardingAttendance,
        'See shortages before they hurt',
        'Net requirements, exceptions and suggested actions flag material and capacity gaps early.',
      ),
      LoginSlide(
        HrmsIllustration.onboardingLeave,
        'Release plans with approvals',
        'Planned orders go to Make, purchase requisitions to Chain, only after the right sign-off.',
      ),
      LoginSlide(
        HrmsIllustration.onboardingPayroll,
        'Connected to every Impacgo product',
        'Make, Chain, Finance, Retail and HRMS exchange events with Plan through one monitored hub.',
      ),
    ],
  );

  static const _presets = <String, LoginBrand>{
    'plan': plan,
    // 'finance': LoginBrand(productName: 'Impacgo Finance', slides: [...]),
    // 'retail': LoginBrand(productName: 'Impacgo Retail', slides: [...]),
  };

  static LoginBrand get current =>
      _presets[const String.fromEnvironment('APP_PRODUCT', defaultValue: 'plan').toLowerCase()] ?? plan;
}
