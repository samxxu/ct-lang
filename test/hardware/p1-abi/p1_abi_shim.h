#ifndef P1_ABI_SHIM_H
#define P1_ABI_SHIM_H

struct Pair {
    int a;
    int b;
};

int shim_pair_sum(struct Pair p);
struct Pair shim_pair_make(int a, int b);
int shim_vsum(int n, ...);

/* C -> Ct callback: implemented in prog.ct, called by shim_call_ct(). */
int ct_abi_add(int a, int b);
int shim_call_ct(int a, int b);

#endif
