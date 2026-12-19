/* OOM injection for core constructors (SH-155).
   The generated C is compiled with -Dmalloc=ct_oom_malloc and
   -Drealloc=ct_oom_realloc; this file is deliberately compiled without those
   macros so it can call the real allocators. */
#include <stddef.h>
#include <stdlib.h>
#include <signal.h>
#include <stdio.h>
#include <unistd.h>
#include "oomshim.h"

static int g_fail;
extern int ct_str_live_count(void);

static void on_abort(int sig)
{
    char buf[64];
    int n = snprintf(buf, sizeof buf, "oom:live=%d\n", ct_str_live_count());
    if (n > 0) {
        ssize_t ignored = write(2, buf, (size_t)n);
        (void)ignored;
    }
    _exit(128 + sig);
}

int oom_case(void)
{
    const char *s = getenv("OOM_CASE");
    return s ? atoi(s) : 0;
}

int oom_enabled(void)
{
    return getenv("OOM_ARM") != 0;
}

void oom_arm(void)
{
    g_fail = 1;
    signal(SIGABRT, on_abort);
}

void *ct_oom_malloc(size_t n)
{
    return g_fail ? 0 : malloc(n);
}

void *ct_oom_realloc(void *p, size_t n)
{
    return g_fail ? 0 : realloc(p, n);
}
