/// Helpers for widget and golden tests. Separate from `ethan_ui.dart` because
/// it imports `flutter_test`, which an app's own code should not.
library;

export 'testing/e_screen_fixture.dart';
export 'testing/e_screenshot_moment.dart';
export 'testing/e_scrolled_pages_golden.dart';
export 'testing/e_page_end_clears_bottom_bar.dart';
export 'testing/e_loaded_images.dart';
export 'testing/e_rendered_screen.dart';
