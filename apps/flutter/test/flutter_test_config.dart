import 'dart:async';

import 'package:rrmobile_demo/sdk/recording.dart';

/// Runs before every test file: the tests check the app, not the SDK, so the SDK is kept out
/// and no test opens a connection to a collector.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Recording.live = false;
  await testMain();
}
