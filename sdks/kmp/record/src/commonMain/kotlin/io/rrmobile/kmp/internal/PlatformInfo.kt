package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi

/** What the meta event says of where the recording was made (specs/platforms/kmp.md, "Meta event"). */
@RRMobileInternalApi
public class PlatformInfo(
    public val os: String,
    public val osVersion: String,
    public val locale: String?,
    public val appVersion: String,
    public val appBuild: String,
)
