import 'recorder_types.dart';
import 'upload_options.dart';

/// [options] with the default in place of every number that is below its least, which is
/// reported. A wrong number stops no recording. [leastWait] is the least of a wait and of a
/// time limit, in milliseconds.
UploadOptions checkedOptions(
  UploadOptions options, {
  required int leastWait,
  required void Function(Object error) report,
}) {
  const UploadOptions standard = UploadOptions(serverUrl: '', publicApiKey: '');
  int checked(String name, int value, int least, int otherwise) {
    if (value >= least) return value;
    report(
      RRMobileError(
        '$name must be $least or more, but is $value; using the default',
      ),
    );
    return otherwise;
  }

  return options.copyWith(
    sessionTimeout: checked(
      'sessionTimeout',
      options.sessionTimeout,
      0,
      standard.sessionTimeout,
    ),
    maxQueueBytes: checked(
      'maxQueueBytes',
      options.maxQueueBytes,
      1,
      standard.maxQueueBytes,
    ),
    sendInterval: checked(
      'sendInterval',
      options.sendInterval,
      leastWait,
      standard.sendInterval,
    ),
    maxRetryInterval: checked(
      'maxRetryInterval',
      options.maxRetryInterval,
      leastWait,
      standard.maxRetryInterval,
    ),
    requestTimeout: checked(
      'requestTimeout',
      options.requestTimeout,
      leastWait,
      standard.requestTimeout,
    ),
    maxRequestBytes: checked(
      'maxRequestBytes',
      options.maxRequestBytes,
      1,
      standard.maxRequestBytes,
    ),
    maxSocketMessageBytes: checked(
      'maxSocketMessageBytes',
      options.maxSocketMessageBytes,
      1,
      standard.maxSocketMessageBytes,
    ),
  );
}
