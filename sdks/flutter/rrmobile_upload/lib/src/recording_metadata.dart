import 'package:rrmobile_record/rrmobile_record.dart' show RRMobile;

import 'addresses.dart';
import 'environment.dart';
import 'recorder_types.dart';
import 'upload_options.dart';

/// The uploader's version, sent as `recordVersion` (specs/api/uploader.md, Recording
/// metadata). The recorder and the uploader share one version (specs/platforms/flutter.md,
/// Name and package, rule 2).
const String uploaderVersion = RRMobile.version;

/// The recording's metadata, in the order of specs/api/uploader.md, Recording metadata.
/// What cannot be read is left out, and reported.
Map<String, Object?> recordingMetadata(
  UploadOptions options,
  Addresses addresses,
  String id,
  UploaderEnvironment environment,
  void Function(Object error) report,
) {
  final bool includePii = options.record.includePii;
  final Map<String, Object?> payload = <String, Object?>{};
  final String? domain =
      options.domain ?? _read(report, () => environment.defaultDomain);
  if (domain != null) payload['domain'] = domain;
  payload['includePii'] = includePii;
  if (!addresses.idInAddress) payload['recordingId'] = id;
  if (includePii) {
    // Recording metadata, rule 2: without includePii the visitor is neither made nor read.
    final String? visitor =
        options.visitor ?? _read(report, environment.visitor);
    if (visitor != null) payload['visitor'] = visitor;
    final String? timeZone = _read(report, environment.timeZone);
    if (timeZone != null) payload['timezone'] = timeZone;
  }
  final String? language = _read(report, environment.language);
  if (language != null) payload['language'] = language;
  if (includePii) {
    final ScreenSize? screen = _read(report, environment.screen);
    if (screen != null) {
      payload['screenWidth'] = screen.width;
      payload['screenHeight'] = screen.height;
      payload['devicePixelRatio'] = screen.devicePixelRatio;
    }
  }
  // A later entry replaces an earlier one with the same name.
  payload.addAll(options.meta);
  payload.remove('recordVersion');
  payload['recordVersion'] = uploaderVersion;
  return payload;
}

T? _read<T>(void Function(Object error) report, T? Function() read) {
  try {
    return read();
  } catch (error) {
    report(RRMobileError('Could not read the recording metadata', error));
    return null;
  }
}
