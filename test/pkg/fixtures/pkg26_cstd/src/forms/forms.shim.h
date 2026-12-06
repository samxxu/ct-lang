/* PKG-26 fixture: C11 constructs other than `_Atomic`. */
_Static_assert(sizeof(int) >= 2, "int is at least two bytes");

static _Alignas(16) int g_forms_aligned;

static inline int ct_pick(int x)
{
    return _Generic(x, int: 1, default: 0);
}
