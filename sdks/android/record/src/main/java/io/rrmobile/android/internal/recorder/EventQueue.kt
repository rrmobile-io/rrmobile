package io.rrmobile.android.internal.recorder

import io.rrmobile.android.Event
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executor
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException
import java.util.concurrent.TimeUnit

/**
 * The recorder's one background thread, and the way of every event to emit: one at a time and in
 * the order of their timestamps. It also hands errors to the app's error handler, on that thread.
 */
internal class EventQueue(
    private val errorHandler: ((Throwable) -> Unit)?,
    private val emitExecutor: Executor?,
    private val emit: (Event, Boolean) -> Unit,
) {
    @Volatile
    private var workerThread: Thread? = null
    private val worker: ExecutorService =
        Executors.newSingleThreadExecutor { task ->
            Thread(task, "rrmobile-recorder").apply { isDaemon = true }.also { workerThread = it }
        }

    /** Held while emit runs, and while [stop] sets [stopped], so no call to emit begins after stop returns. */
    private val emitLock = Any()

    /** Orders the queue: an event's timestamp is taken while it is put on the queue. */
    private val queueLock = Any()
    private var lastTimestamp = 0L

    @Volatile
    var stopped = false
        private set

    /** Any thread, also from inside emit. No call to emit begins after this returns. False when it was stopped before. */
    fun stop(): Boolean {
        synchronized(emitLock) {
            if (stopped) return false
            stopped = true
        }
        return true
    }

    /** Runs [last] on the background thread, after what waits there, and ends that thread. */
    fun close(last: () -> Unit) {
        try {
            worker.execute { last() }
        } catch (_: RejectedExecutionException) {
        }
        worker.shutdown()
    }

    /**
     * Puts a task on the background thread's queue. The timestamp is taken here, under a lock,
     * so events are queued in the order of their timestamps whatever thread they come from.
     */
    fun enqueue(task: (timestamp: Long) -> Unit) {
        synchronized(queueLock) {
            if (stopped) return
            lastTimestamp = maxOf(lastTimestamp, System.currentTimeMillis())
            val timestamp = lastTimestamp
            try {
                worker.execute { guarded { task(timestamp) } }
            } catch (_: RejectedExecutionException) {
                // Stopped between the check and the hand-over. Nothing to deliver.
            }
        }
    }

    /** Hands one event to emit. Background thread. */
    fun deliver(
        event: Event,
        isCheckout: Boolean,
    ) {
        val executor = emitExecutor
        if (executor == null) {
            call(event, isCheckout)
            return
        }
        // Whatever the executor, events reach emit one at a time and in order.
        val done = CountDownLatch(1)
        try {
            executor.execute {
                try {
                    call(event, isCheckout)
                } finally {
                    done.countDown()
                }
            }
        } catch (error: Throwable) {
            report(error)
            return
        }
        while (!stopped && !done.await(100, TimeUnit.MILLISECONDS)) {
            // Waiting for the app's executor to run emit.
        }
    }

    private fun call(
        event: Event,
        isCheckout: Boolean,
    ) {
        synchronized(emitLock) {
            if (stopped) return
            try {
                emit(event, isCheckout)
            } catch (error: Throwable) {
                report(error)
            }
        }
    }

    /** The recorder never throws into the app. */
    private inline fun guarded(block: () -> Unit) {
        try {
            block()
        } catch (error: Throwable) {
            report(error)
        }
    }

    /** The error handler is called on the recorder's background thread, whichever thread the error happened on. */
    fun report(error: Throwable) {
        val handler = errorHandler ?: return
        if (Thread.currentThread() === workerThread) {
            try {
                handler(error)
            } catch (_: Throwable) {
                // An error handler that throws must not reach the app either.
            }
            return
        }
        try {
            worker.execute {
                try {
                    handler(error)
                } catch (_: Throwable) {
                }
            }
        } catch (_: RejectedExecutionException) {
            // The recording has stopped.
        }
    }
}
