import 'package:rrmobile_record/guest.dart' show SettingsReader, recordSettings;

import 'allowed_redirects.dart';
import 'upload_options.dart';

/// What only the app sets, on any platform: where recordings go, code, and what says which app it
/// is.
const Set<String> _appOnly = <String>{
  'serverUrl',
  'publicApiKey',
  'emit',
  'domain',
  'visitor',
};

/// The uploader's options that [settings] hold, over the app's own (specs/api/uploader.md, "Options
/// from data"). A new option that is data gets its line here.
UploadOptions uploadSettings(Object settings, UploadOptions base) =>
    SettingsReader.apply(
      settings,
      base,
      base.record.errorHandler,
      (SettingsReader reader) => _read(reader, base),
    );

UploadOptions _read(SettingsReader settings, UploadOptions base) {
  final SettingsReader? meta = settings.inner('meta');
  final SettingsReader? record = settings.inner('record');
  final UploadOptions options = base.copyWith(
    meta: meta == null
        ? null
        : <String, Object>{...base.meta, ...meta.metadata()},
    sessionTimeout: settings.integer('sessionTimeout'),
    maxQueueBytes: settings.integer('maxQueueBytes'),
    sendInterval: settings.integer('sendInterval'),
    maxRetryInterval: settings.integer('maxRetryInterval'),
    requestTimeout: settings.integer('requestTimeout'),
    maxRequestBytes: settings.integer('maxRequestBytes'),
    maxSocketMessageBytes: settings.integer('maxSocketMessageBytes'),
    compressRequests: settings.boolean('compressRequests'),
    allowedRedirects: settings.word(
      'allowedRedirects',
      <String, AllowedRedirects>{
        for (final AllowedRedirects one in AllowedRedirects.values)
          one.name: one,
      },
    ),
    record: record == null ? null : recordSettings(record, base.record),
  );
  settings.reportOthers(_appOnly);
  return options;
}
