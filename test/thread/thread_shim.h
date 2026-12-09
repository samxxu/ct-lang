/* C pthread shim for the THREAD-1 / T1 probes.
 *
 * The Ct side never includes <pthread.h>.  It sees only this typed entry ABI:
 * a C function pointer plus a `void *context`, exactly the interface the
 * threading contract recommends (docs/threading-contract.md §4).  The handle
 * is opaque to Ct, so a probe can demonstrate "the shim owns the thread
 * handle, the package releases it once" without teaching the language any
 * thread type.
 *
 * This file is probe support, not a product runtime: no compiler or lib/core
 * unit links it.
 */
#ifndef CT_THREAD_SHIM_H
#define CT_THREAD_SHIM_H

struct CtThread;

typedef void *(*CtThreadFn)(void *context);

struct CtThread *ct_thread_new(void);
int ct_thread_start(struct CtThread *t, CtThreadFn fn, void *context);
int ct_thread_join(struct CtThread *t);
void ct_thread_free(struct CtThread *t);

#endif
