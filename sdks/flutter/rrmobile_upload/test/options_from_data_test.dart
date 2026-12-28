// The cases are read from a file, which a browser cannot do.
@TestOn('vm')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_upload/rrmobile_upload.dart';

import 'support/settings_cases.dart';

/// `UploadOptions.from` (specs/api/uploader.md, "Options from data"). The record options have a
/// test of their own.
void main() {
  runSettingsCases<UploadOptions>(
    'upload',
    own: (void Function(Object error) report) => UploadOptions(
      serverUrl: 'https://own.example',
      publicApiKey: 'own',
      record: RecordOptions(errorHandler: report),
    ),
    from: UploadOptions.from,
    describe: _describe,
  );
}

Map<String, Object?> _describe(UploadOptions options) {
  expect(options.serverUrl, 'https://own.example');
  expect(options.publicApiKey, 'own');
  return <String, Object?>{
    'meta': options.meta,
    'sessionTimeout': options.sessionTimeout,
    'maxQueueBytes': options.maxQueueBytes,
    'sendInterval': options.sendInterval,
    'maxRetryInterval': options.maxRetryInterval,
    'requestTimeout': options.requestTimeout,
    'maxRequestBytes': options.maxRequestBytes,
    'maxSocketMessageBytes': options.maxSocketMessageBytes,
    'compressRequests': options.compressRequests,
    'allowedRedirects': options.allowedRedirects.name,
    'record': <String, Object?>{
      'maskAllInputs': options.record.maskAllInputs,
      'includePii': options.record.includePii,
      'blockSelector': options.record.blockSelector,
      'sampling': <String, Object?>{'scroll': options.record.sampling.scroll},
    },
  };
}
