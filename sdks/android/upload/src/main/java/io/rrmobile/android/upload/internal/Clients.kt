package io.rrmobile.android.upload.internal

import io.rrmobile.android.upload.AllowedRedirects
import okhttp3.HttpUrl
import okhttp3.Interceptor
import okhttp3.OkHttpClient
import okhttp3.Response
import okhttp3.WebSocket
import java.util.concurrent.TimeUnit

/**
 * Lets OkHttp follow a redirect only to the scheme, host and port that were asked. For any other it
 * takes the `Location` header away, so the redirect itself is the answer, which is not a success.
 */
internal object SameHostRedirects : Interceptor {
    override fun intercept(chain: Interceptor.Chain): Response {
        val request = chain.request()
        val response = chain.proceed(request)
        if (!response.isRedirect) return response
        val target = response.header("Location")?.let { request.url.resolve(it) }
        return if (same(request.url, target)) response else response.newBuilder().removeHeader("Location").build()
    }

    fun same(
        asked: HttpUrl,
        target: HttpUrl?,
    ): Boolean = target != null && target.scheme == asked.scheme && target.host == asked.host && target.port == asked.port
}

/**
 * The same rule for the opening of a WebSocket. OkHttp runs no network interceptor there, so this
 * one follows a redirect to the same host itself, on a client that follows none.
 */
internal object SameHostSocketRedirects : Interceptor {
    private const val MOST = 20

    override fun intercept(chain: Interceptor.Chain): Response {
        var request = chain.request()
        var response = chain.proceed(request)
        var followed = 0
        while (response.isRedirect && followed++ < MOST) {
            val target = response.header("Location")?.let { request.url.resolve(it) }
            if (target == null || !SameHostRedirects.same(request.url, target)) break
            response.close()
            request = request.newBuilder().url(target).build()
            response = chain.proceed(request)
        }
        return response
    }
}

/** The client that opens the WebSocket, made from the app's. */
internal fun socketClient(
    client: OkHttpClient,
    redirects: AllowedRedirects,
): OkHttpClient =
    when (redirects) {
        AllowedRedirects.ANY -> {
            client
        }

        AllowedRedirects.NONE -> {
            client
                .newBuilder()
                .followRedirects(false)
                .followSslRedirects(false)
                .build()
        }

        AllowedRedirects.SAME_HOST -> {
            client
                .newBuilder()
                .followRedirects(false)
                .followSslRedirects(false)
                .addInterceptor(SameHostSocketRedirects)
                .build()
        }
    }

/** The client that sends the requests, made from the app's. */
internal fun postClient(
    client: OkHttpClient,
    redirects: AllowedRedirects,
    /** The option `requestTimeout`, in milliseconds. */
    timeout: Long,
): OkHttpClient =
    client
        .newBuilder()
        // OkHttp refuses a longer time than this.
        .callTimeout(minOf(timeout, Int.MAX_VALUE.toLong()), TimeUnit.MILLISECONDS)
        // That time is the only one: OkHttp's own limits of 10 seconds would end a longer one early.
        .connectTimeout(0, TimeUnit.MILLISECONDS)
        .readTimeout(0, TimeUnit.MILLISECONDS)
        .writeTimeout(0, TimeUnit.MILLISECONDS)
        .apply {
            when (redirects) {
                AllowedRedirects.ANY -> Unit
                AllowedRedirects.NONE -> followRedirects(false).followSslRedirects(false)
                AllowedRedirects.SAME_HOST -> addNetworkInterceptor(SameHostRedirects)
            }
        }.build()
