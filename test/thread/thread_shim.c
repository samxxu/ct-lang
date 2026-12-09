/* C pthread shim for the THREAD-1 / T1 probes.  See thread_shim.h.
 *
 * Returning non-zero from ct_thread_start/ct_thread_join is the explicit
 * error code the contract asks a package to provide (§6: thread creation /
 * join failure must be visible); the probes check those codes instead of
 * ignoring them.
 */
#include "thread_shim.h"

#include <pthread.h>
#include <stdlib.h>

struct CtThread {
    pthread_t handle;
    CtThreadFn fn;
    void *context;
    int started;
};

struct CtThread *ct_thread_new(void)
{
    return (struct CtThread *)calloc(1, sizeof(struct CtThread));
}

static void *ct_thread_trampoline(void *arg)
{
    struct CtThread *t = (struct CtThread *)arg;
    return t->fn(t->context);
}

int ct_thread_start(struct CtThread *t, CtThreadFn fn, void *context)
{
    if (t == 0 || fn == 0)
        return 1;
    t->fn = fn;
    t->context = context;
    if (pthread_create(&t->handle, 0, ct_thread_trampoline, t) != 0)
        return 2;
    t->started = 1;
    return 0;
}

int ct_thread_join(struct CtThread *t)
{
    if (t == 0 || !t->started)
        return 1;
    return pthread_join(t->handle, 0) == 0 ? 0 : 2;
}

void ct_thread_free(struct CtThread *t)
{
    free(t);
}
