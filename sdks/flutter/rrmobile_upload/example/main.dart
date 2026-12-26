// Material ships with Flutter. From Flutter 3.47 it is also the package material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:rrmobile_record/rrmobile_record.dart';
import 'package:rrmobile_upload/rrmobile_upload.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Starts the recorder as well, so the app does not call RRMobile.record.
  RRMobileUpload.start(
    UploadOptions(
      // Your backend. The uploader puts the recording's ID in place of {recordingId}.
      // To watch the replay on your own computer, see https://www.rrmobile.io/docs/guide/local
      serverUrl:
          'https://replay.example.com/recordings/{recordingId}/events/ws',
      publicApiKey: 'public_key_...',
      meta: const {'environment': 'production'},
      record: RecordOptions(
        errorHandler: (error) => debugPrint('replay: $error'),
      ),
    ),
  );
  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Names each screen of the recording by its route.
      navigatorObservers: [RRScreenObserver()],
      initialRoute: '/cart',
      routes: {'/cart': (context) => const CartScreen()},
    );
  }
}

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cart')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('3 items'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              // A point on the replay's timeline, and data about the whole recording.
              RRMobileUpload.addAnnotation(
                const RRAnnotation.timelineMarker('Checkout started'),
              );
              RRMobileUpload.addMeta({'cartSize': 3});
            },
            child: const Text('Check out'),
          ),
          TextButton(
            // The ID the recording is stored under, for a bug report.
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Recording ${RRMobileUpload.getRecordingId()}'),
              ),
            ),
            child: const Text('Report a problem'),
          ),
          TextButton(
            // The next start carries on with the same recording. To begin a new one, such as
            // after a sign-out, pass true.
            onPressed: () => RRMobileUpload.stop(resetRecordingId: false),
            child: const Text('Pause recording'),
          ),
        ],
      ),
    );
  }
}
