import 'package:integration_test/integration_test_driver.dart';

/// Driver untuk menjalankan integration test di Chrome (web):
///   chromedriver --port=4444
///   flutter drive --driver=test_driver/integration_test.dart \
///     --target=integration_test/app_test.dart -d chrome
Future<void> main() => integrationDriver();
