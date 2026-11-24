import 'package:material_ui/material_ui.dart';

/// Layout classes of the mobile-first shell (`responsive.md`).
enum Breakpoint {
  /// Under 600 dp: phones. Bottom navigation, one column, full-screen detail.
  compact,

  /// 600 to 1023 dp: tablets. Icon rail, two columns, bottom-sheet detail.
  medium,

  /// 1024 to 1439 dp: desktop. 232 dp sidebar, 340 dp detail drawer.
  expanded,

  /// 1440 dp and wider: the same three panes with more room.
  large;

  static const double mediumFrom = 600;
  static const double expandedFrom = 1024;
  static const double largeFrom = 1440;

  static Breakpoint fromWidth(double width) {
    if (width < mediumFrom) return compact;
    if (width < expandedFrom) return medium;
    if (width < largeFrom) return expanded;
    return large;
  }

  /// The breakpoint of the window, from the nearest [BreakpointScope].
  static Breakpoint of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<BreakpointScope>();
    assert(scope != null, 'No BreakpointScope above this context');
    return scope?.breakpoint ?? fromWidth(MediaQuery.sizeOf(context).width);
  }

  bool get isCompact => this == compact;
  bool get isMedium => this == medium;

  /// Whether the 232 dp sidebar and the 340 dp detail drawer are shown.
  bool get hasSidebar => index >= expanded.index;

  /// Memory cards per row.
  int get columns => this == compact ? 1 : 2;
}

/// Publishes the window's [Breakpoint] to the whole app. Wrap the app once, so no
/// widget needs to read `MediaQuery.size` for layout decisions.
class BreakpointScope extends InheritedWidget {
  const BreakpointScope({required this.breakpoint, required super.child, super.key});

  final Breakpoint breakpoint;

  /// Builds a scope from the available width.
  static Widget fromConstraints({required Widget child}) => LayoutBuilder(
    builder: (context, constraints) =>
        BreakpointScope(breakpoint: Breakpoint.fromWidth(constraints.maxWidth), child: child),
  );

  @override
  bool updateShouldNotify(BreakpointScope oldWidget) => breakpoint != oldWidget.breakpoint;
}
