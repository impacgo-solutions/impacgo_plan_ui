import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/theme/app_colors.dart';

/// The HRMS illustration set (`assets/illustrations/*.svg`, 320 x 240,
/// recoloured to the app's brand blue).
///
/// Used by [EmptyState], [LoadErrorState], the login screen, the welcome
/// dialog and the notification panel. The art is decorative: the caption
/// next to it always says what the state is, so it is hidden from screen
/// readers.
enum HrmsIllustration {
  emptyEmployees('empty-employees'),
  noSearchResults('no-search-results'),
  noLeaveRequests('no-leave-requests'),
  noAttendance('no-attendance'),
  noDocuments('no-documents'),
  noNotifications('no-notifications'),
  error('error-something-went-wrong'),
  offline('offline'),
  pageNotFound('page-not-found'),
  accessDenied('access-denied'),
  onboardingAttendance('onboarding-attendance'),
  onboardingLeave('onboarding-leave'),
  onboardingPayroll('onboarding-payroll'),
  loginHero('login-hero'),
  resetLinkSent('reset-link-sent'),
  welcome('welcome'),
  // Module set.
  noOrganization('no-organization'),
  noProjects('no-projects'),
  noGoals('no-goals'),
  noCourses('no-courses'),
  noAssets('no-assets'),
  noBenefits('no-benefits'),
  noJobs('no-jobs'),
  noExpenses('no-expenses'),
  noPayslips('no-payslips'),
  noActivity('no-activity'),
  success('success'),
  maintenance('maintenance');

  const HrmsIllustration(this.file);
  final String file;

  String get asset => 'assets/illustrations/$file.svg';

  /// Width / height of every drawing in the set.
  static const double aspectRatio = 320 / 240;
}

/// Picks the illustration that matches an empty-state caption, so the
/// ~165 existing `EmptyState(message: ...)` call sites get fitting art
/// without each one being edited.
///
/// Order matters -- the first group that matches wins:
/// - "No leave requests match the filters" is a search result, not an
///   empty leave list, so search is checked first;
/// - states (not found, coming soon, history) beat modules;
/// - the specific module sets (expenses before payroll, assets before
///   payroll, ...) beat the broad attendance / leave / people groups.
HrmsIllustration illustrationForText(String text) {
  final t = text.toLowerCase();
  bool has(List<String> words) => words.any(t.contains);

  if (has(['match', 'no results', 'selected filter', 'search', 'no data found'])) {
    return HrmsIllustration.noSearchResults;
  }
  if (has(['notification'])) return HrmsIllustration.noNotifications;
  if (has([
    "don't have access", 'no access', 'not allowed', 'restricted',
    'permission denied', "don't have permission", 'not permitted',
    'access denied', 'do not have permission', 'do not have access',
  ])) {
    return HrmsIllustration.accessDenied;
  }
  if (has(['not found', 'could not be found', 'does not exist', 'no longer available'])) {
    return HrmsIllustration.pageNotFound;
  }
  if (has(['not available yet', 'not yet available', 'coming soon', 'under maintenance']) ||
      (t.contains('not available') && t.contains(' yet'))) {
    return HrmsIllustration.maintenance;
  }
  if (has(['history', 'activity', 'audit', 'recent change', 'timeline'])) {
    return HrmsIllustration.noActivity;
  }
  if (has(['expense', 'reimburse', 'travel', 'claim', 'receipt', 'trip'])) {
    return HrmsIllustration.noExpenses;
  }
  if (has(['asset', 'device', 'laptop', 'equipment', 'inventory'])) {
    return HrmsIllustration.noAssets;
  }
  if (has([
    'payslip', 'salary', 'payroll', 'loan', 'advance', 'tax', 'declaration',
    'deduction', 'ctc', 'bonus', 'arrear', 'settlement', 'pay run', 'compensation',
  ])) {
    return HrmsIllustration.noPayslips;
  }
  if (has(['benefit', 'perk', 'insurance', 'wellness'])) {
    return HrmsIllustration.noBenefits;
  }
  if (has(['course', 'training', 'certific', 'learning', 'catalog'])) {
    return HrmsIllustration.noCourses;
  }
  if (has(['goal', 'okr', 'kpi', 'review cycle', 'appraisal', 'skill', 'objective', ' rating', 'feedback'])) {
    return HrmsIllustration.noGoals;
  }
  if (has([
    'branch', 'department', 'designation', 'business unit', 'division',
    'org chart', 'org-placement', 'organization', 'organisation', 'bands',
    ' grade', 'cost centre', 'cost center', 'hierarch',
  ])) {
    return HrmsIllustration.noOrganization;
  }
  if (has(['project', 'sprint', 'release', 'milestone', 'epic', 'subtask', 'kanban', 'program', 'task'])) {
    return HrmsIllustration.noProjects;
  }
  if (has(['job', 'opening', 'requisition', 'offer', 'vacanc', 'hiring', 'position'])) {
    return HrmsIllustration.noJobs;
  }
  if (has([
    'attendance', 'timesheet', 'time logged', 'work entr', 'shift', 'overtime',
    'regulariz', 'check-in', 'check in', 'exception', 'holiday',
  ])) {
    return HrmsIllustration.noAttendance;
  }
  if (has(['leave', 'withdrawal', 'approval', 'pending', 'decision', 'decided', 'caught up'])) {
    return HrmsIllustration.noLeaveRequests;
  }
  if (has([
    'employee', 'member', 'user', 'candidate', 'joiner', 'direct report',
    'people', 'nobody', 'recognition', 'interview', 'team',
    'transfer', 'promotion', 'offboard', 'onboard', 'no exits',
  ])) {
    return HrmsIllustration.emptyEmployees;
  }
  return HrmsIllustration.noDocuments;
}

/// Swaps the light-background colours of the set for the app's dark
/// surfaces (the README's dark-mode recipe), keeping the brand / accent /
/// status colours as they are.
class _DarkColorMapper extends ColorMapper {
  const _DarkColorMapper();

  static const Map<int, int> _map = {
    0xFFEAF0FF: 0xFF1D2840, // background blob
    0xFFF7F9FF: 0xFF161E31,
    0xFFF6F8FE: 0xFF232C40, // card gradient end
    0xFFF4F6FB: 0xFF20293C, // neutral cells
    0xFFF3F6FF: 0xFF1C2538,
    0xFFEEF1F9: 0xFF262F44,
    0xFFE4E8F2: 0xFF33405C, // borders
    0xFFE2E7F2: 0xFF33405C,
    0xFFDDE2EC: 0xFF39465F,
    0xFFCDD5E6: 0xFF435069,
    0xFFC3CBDA: 0xFF46526E, // dot grid
    0xFFC9D8FF: 0xFF34487A, // primary light
    0xFFE4ECFF: 0xFF26365C,
    0xFFD6E1FB: 0xFF2E4170,
    0xFFC9D6F5: 0xFF34466F,
    0xFFFFF0D9: 0xFF3A3020,
    0xFFDDF7EB: 0xFF173A2C,
    0xFF3A4766: 0xFF7E8BA6, // dark "ink" would vanish on a dark card
    0xFF1F2940: 0xFF56647F,
  };

  @override
  Color substitute(String? id, String elementName, String attributeName, Color color) {
    final argb = color.toARGB32();
    // White card gradients become a dark card; white ticks / strokes on
    // coloured badges stay white.
    if (argb == 0xFFFFFFFF) {
      return attributeName == 'stop-color' ? const Color(0xFF2A3449) : color;
    }
    final mapped = _map[argb];
    return mapped == null ? color : Color(mapped);
  }
}

/// One illustration from the set, sized by [width] (height follows the
/// 4:3 drawing), with a soft fade/slide-in and an optional gentle float.
///
/// Both animations are skipped when the platform asks for reduced motion.
class IllustrationView extends StatefulWidget {
  const IllustrationView(
    this.illustration, {
    super.key,
    this.width = 240,
    this.float = true,
    this.entrance = true,
  });

  /// Global switch for the float drift -- the test suite turns it off
  /// (test/flutter_test_config.dart) so `pumpAndSettle` does not run the
  /// fake clock ~20 s past short-lived toasts.
  static bool floatEnabled = true;

  final HrmsIllustration illustration;
  final double width;

  /// Slow up-and-down drift (a few pixels) while on screen.
  final bool float;

  /// Fade + slide up the first time it is shown.
  final bool entrance;

  @override
  State<IllustrationView> createState() => _IllustrationViewState();
}

class _IllustrationViewState extends State<IllustrationView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  bool _floatStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.float && !reduce && IllustrationView.floatEnabled) {
      // A few slow drifts, then it rests at its base position: noticeable
      // when the state appears, never a constant distraction (and widget
      // tests' pumpAndSettle still settles).
      if (!_floatStarted) {
        _floatStarted = true;
        _float.repeat(reverse: true, count: 6);
      }
    } else {
      _float.stop();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.width / HrmsIllustration.aspectRatio;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    Widget art = SvgPicture(
      SvgAssetLoader(
        widget.illustration.asset,
        colorMapper: AppColors.isDark ? const _DarkColorMapper() : null,
      ),
      // A new key per theme so the dark / light version is re-parsed.
      key: ValueKey('${widget.illustration.file}-${AppColors.isDark}'),
      width: widget.width,
      height: height,
      excludeFromSemantics: true,
      placeholderBuilder: (_) => SizedBox(width: widget.width, height: height),
    );

    if (widget.float && !reduce && IllustrationView.floatEnabled) {
      art = AnimatedBuilder(
        animation: _float,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, -4 * Curves.easeInOut.transform(_float.value)),
          child: child,
        ),
        child: art,
      );
    }

    // Shrinks (keeping 4:3) when the space is narrower than [width], so a
    // narrow card or phone never overflows.
    art = RepaintBoundary(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.width, maxHeight: height),
        child: AspectRatio(
          aspectRatio: HrmsIllustration.aspectRatio,
          child: FittedBox(fit: BoxFit.contain, child: art),
        ),
      ),
    );

    if (!widget.entrance || reduce) return art;
    return FadeSlideIn(child: art);
  }
}

/// Fades its child in while sliding it up a few pixels -- the entrance used
/// for illustrated states and their captions.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 480),
    this.offset = 12,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offset;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    final total = delay + duration;
    final start = total.inMilliseconds == 0 ? 0.0 : delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, offset * (1 - t)), child: c),
      ),
      child: child,
    );
  }
}
