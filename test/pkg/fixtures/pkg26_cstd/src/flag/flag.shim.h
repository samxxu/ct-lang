/* PKG-26 fixture: the C11 construct lives only in the shim header. */
static _Atomic(int) g_flag_bumps;

static inline int ct_bump(int *p)
{
    g_flag_bumps++;
    return ++*p;
}
