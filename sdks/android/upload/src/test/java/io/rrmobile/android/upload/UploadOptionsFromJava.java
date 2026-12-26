package io.rrmobile.android.upload;

import io.rrmobile.android.RecordOptions;

/** The options as an app in Java writes them (specs/platforms/android.md, "Options in Kotlin"). */
final class UploadOptionsFromJava {
    private UploadOptionsFromJava() {}

    static UploadOptions options() {
        RecordOptions.Builder record = new RecordOptions.Builder();
        record.setIncludePii(true);
        UploadOptions.Builder upload = new UploadOptions.Builder("https://replay.example.com", "key");
        upload.setRecord(record.build());
        return upload.build();
    }
}
