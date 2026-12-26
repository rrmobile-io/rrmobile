// Material ships with Flutter. From Flutter 3.47 it is also the package material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:rrmobile_record/rrmobile_record.dart';

/// The events of the recording. An app writes them to a file or sends them to its backend, and
/// `rrmobile_upload` does the sending for an app that wants it done.
final List<RREvent> events = <RREvent>[];

/// The recording, which `stop` ends.
late final StopHandle recording;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  recording = RRMobile.record(
    emit: (event, isCheckout) => events.add(event),
    options: RecordOptions(
      errorHandler: (error) => debugPrint('replay: $error'),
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
      initialRoute: '/sign-in',
      routes: {
        '/sign-in': (context) => const SignInScreen(),
        '/account': (context) => const AccountScreen(),
      },
    );
  }
}

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // What users type is masked, with nothing to set.
          const TextField(decoration: InputDecoration(labelText: 'Email')),
          const TextField(
            obscureText: true,
            decoration: InputDecoration(labelText: 'Password'),
          ),
          // This field holds nothing private, so its text may show in the replay.
          const RRUnmask(
            child: TextField(decoration: InputDecoration(labelText: 'City')),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              RRMobile.addCustomEvent('signed-in', {'method': 'email'});
              Navigator.of(context).pushNamed('/account');
            },
            child: const Text('Sign in'),
          ),
        ],
      ),
    );
  }
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // The replay shows this text masked.
          const RRMask(child: Text('Member 0042')),
          // The replay shows an empty box in place of this card.
          const RRBlock(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Balance: 120.00'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              recording.stop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Recorded ${events.length} events')),
              );
            },
            child: const Text('Stop recording'),
          ),
        ],
      ),
    );
  }
}
