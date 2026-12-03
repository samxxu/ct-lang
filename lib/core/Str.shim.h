/*
 * Str.shim.h - the one C base behind the core string family (`Str`, `String`,
 * `char *` / `CharStr`).
 *
 * D-036 D5. Every name here is `static inline` and header-only: there is no
 * `.shim.c` and no exported symbol. The mapping unit `CharStr.m.ct` and the
 * `Str` / `String` units call these functions; the compiler auto-detects
 * `Str.shim.h` next to `Str.h.ct`, copies it into the product, and includes it
 * from a consumer's `.c` before the call sites.
 *
 * The print path is one kernel, `ct_str_emit` (a NUL-terminated format view,
 * one `vfprintf`, an optional `'\n'`), plus two thin variadic adapters: the
 * `char *` user path `ct_str_emit_cstr`, and the compiler's raw template
 * adapter `ct_str_emit_raw` (constant `"%.*s"`, data never parsed). The other
 * shared primitives are `ct_str_len`, `ct_str_find_n` and `ct_str_compare_n`.
 * The rest are the migrated old-prefixed recipes under the `ct_` prefix (`ct_`
 * is the family already used by `ct_str_seq_len` / `ct_str_alloc` /
 * `ct_str_view`).
 *
 * The file deliberately carries no POSIX feature macro and does not include
 * `<strings.h>`: `Str.h` may include it at any position, and glibc's
 * `<stdio.h>` + `-std=c99` combination stops declaring `strcasecmp`. The
 * ASCII case fold is written out, which is byte-deterministic on every
 * platform and equivalent to `strcasecmp` in the C locale (Ct has no
 * `setlocale` API).
 *
 * const contract (LANG-47 / CQ-11): a `Str` receiver is a read-only borrowed
 * range, so every source parameter here is `const char *` and `.ptr` itself is
 * `const char *` in `Str.h.ct`. The owner `String` keeps `char *ptr`; its
 * `as_str()` / `get()` / `byte_slice()` views narrow through
 * `ct_str_view(const char *, int)`. Functions that write take an explicit
 * `char *` (or `void *` for an owning `String` sink) named `dst` / `out`, never
 * a `Str`; there is no writable alias to a borrowed range. The append family
 * below grows an owning `struct String` payload through its mirror, which is
 * the owner side, not a `Str` view. Layout is unchanged: `Str` and `String`
 * are 16 bytes on LP64.
 *
 * Nothing allocates: an output buffer and its capacity are always passed in,
 * and a buffer that is too small is -1, never a silent truncation. A missing
 * needle or index is -1, a boolean is 0 or 1.
 *
 * License: same as the rest of the compiler (see LICENSE / LICENSE.EXCEPTION).
 */
#ifndef CT_STR_SHIM_H
#define CT_STR_SHIM_H

#include <stdio.h>
#include <stdarg.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>

/* LANG-35 S1a: the kernel copies the format range onto the stack (C99 VLA).
   Above this many bytes the stack would carry the whole string, so the range
   is written as raw bytes instead and `%` conversions are not parsed. Kept
   well under the smallest default thread stack (macOS 512 KB) so a routine
   long message never comes near it, while normal formatted messages do not
   hit the boundary. Published in the spec: >= 32 KB means "data, not format". */
#define CT_STR_EMIT_STACK_CAP 32768

/* The C library spells the errno lvalue differently per platform. An all-caps
   name is emitted verbatim by the CT parser when it expands this shim in
   compile mode, so this macro is the one spelling both modes share. */
#if defined(__APPLE__)
#define CT_STR_ERRNO (*__error())
#else
#define CT_STR_ERRNO (*__errno_location())
#endif
#define CT_STR_ERRNO_CLEAR() (CT_STR_ERRNO = 0)

/* D-036 D5: every recipe is `static inline`, and compile mode expands the
   whole shim into the product (where clang warns about an unused static
   function defined in a `.c`). These `unused` prototypes suppress only
   that warning; GCC and clang both honour the attribute in this
   position, and a header include is unaffected. */
static int ct_str_len(const char *s) __attribute__((unused));
static void ct_str_emit(const char *fmt, int n, va_list ap, int newline) __attribute__((unused));
static void ct_str_emit_cstr(const char *s, int newline, ...) __attribute__((unused));
static void ct_str_emit_raw(int newline, ...) __attribute__((unused));
static int ct_str_append(void *dst, const char *p, int n) __attribute__((unused));
static int ct_str_append_int(void *dst, long v) __attribute__((unused));
static int ct_str_append_bool(void *dst, int v) __attribute__((unused));
static void ct_str_write(void *out, const char *p, int n, int newline) __attribute__((unused));
static void ct_str_write_cstr(void *out, const char *s, int newline) __attribute__((unused));
static void *ct_str_stdout(void) __attribute__((unused));
static void *ct_str_stderr(void) __attribute__((unused));
static int ct_str_find_n(const char *s, int slen,
                                const char *needle, int nlen, int from) __attribute__((unused));
static int ct_str_compare_n(const char *a, int alen,
                                   const char *b, int blen) __attribute__((unused));
static int ct_str_find(const char *s, const char *needle) __attribute__((unused));
static int ct_str_find_char(const char *s, int c) __attribute__((unused));
static int ct_str_starts_with(const char *s, const char *prefix) __attribute__((unused));
static int ct_str_ends_with(const char *s, const char *suffix) __attribute__((unused));
static int ct_str_copy(const char *s, char *out, int cap) __attribute__((unused));
static int ct_str_slice_copy(const char *s, int start, int end, char *out, int cap) __attribute__((unused));
static int ct_str_concat(const char *a, const char *b, char *out, int cap) __attribute__((unused));
static int ct_str_lower(const char *s, char *out, int cap) __attribute__((unused));
static int ct_str_upper(const char *s, char *out, int cap) __attribute__((unused));
static int ct_str_compare_cstr(const char *a, const char *b) __attribute__((unused));
static void ct_str_copy_from(char *dst, const char *src, int n) __attribute__((unused));
static void ct_str_move_from(char *dst, const char *src, int n) __attribute__((unused));
static void ct_str_fill(char *dst, int c, int n) __attribute__((unused));
static int ct_str_compare_with(const char *a, const char *b, int n) __attribute__((unused));
static char *ct_str_find_byte(const char *s, int c, int n) __attribute__((unused));
static int ct_str_compare_prefix(const char *a, const char *b, int n) __attribute__((unused));
static int ct_str_split_into(const char *s, const char *sep,
                                     char *out, int cap, int slot_size) __attribute__((unused));
static int ct_str_to_int(const char *s) __attribute__((unused));
static double ct_str_to_double(const char *s) __attribute__((unused));
static int ct_str_only_blank_after(const char *end) __attribute__((unused));
static int ct_str_has_leading_minus(const char *s) __attribute__((unused));
static int ct_str_parse_long(const char *s, long *out) __attribute__((unused));
static int ct_str_parse_long_long(const char *s, long long *out) __attribute__((unused));
static int ct_str_parse_unsigned_long(const char *s, unsigned long *out) __attribute__((unused));
static int ct_str_parse_real(const char *s, double *out) __attribute__((unused));
static int ct_str_reverse_find_char(const char *s, int c) __attribute__((unused));
static int ct_str_compare_ignore_case(const char *a, const char *b) __attribute__((unused));
static int ct_str_span_of(const char *s, const char *accept) __attribute__((unused));
static int ct_str_span_not_of(const char *s, const char *reject) __attribute__((unused));
static int ct_str_find_any(const char *s, const char *accept) __attribute__((unused));
static int ct_str_compare_locale(const char *a, const char *b) __attribute__((unused));
static int ct_str_transform_locale(const char *s, char *out, int cap) __attribute__((unused));


/* Length in bytes (0 when `s` is NULL). */
static inline int ct_str_len(const char *s)
{
    int n;

    if (!s) return 0;
    for (n = 0; s[n]; n++) {
    }
    return n;
}

/* LANG-35 S1: the one formatting kernel behind `print()` / `println()`.
   `fmt[0..n)` is the format string; a length-prefixed receiver (`Str` /
   `String`) has no guaranteed NUL, so the kernel copies the range into a
   NUL-terminated view first (C99 VLA, no heap). `vfprintf` performs the C
   conversions; `newline` appends exactly one '\n'. The buffer, `stdout` and
   the ignored error results live only here. `ap` is owned by the caller, so
   `print` and `println` differ only in the `newline` bit. A range of
   `CT_STR_EMIT_STACK_CAP` bytes or longer is written as raw bytes instead
   (S1a): the stack never carries it, and its `%` is data, not a conversion. */
static inline void ct_str_emit(const char *fmt, int n, va_list ap, int newline)
{
    int i;

    if (!fmt) {
        fmt = "";
        n = 0;
    }
    if (n < 0) n = 0;
    if (n >= CT_STR_EMIT_STACK_CAP) {
        /* Long strings are data, not format text: write the bytes as-is so the
           stack never carries the whole range (LANG-35 S1a). */
        (void)fwrite(fmt, 1, (size_t)n, stdout);
    } else {
        char view[n + 1];
        for (i = 0; i < n; i++) view[i] = fmt[i];
        view[n] = 0;
        (void)vfprintf(stdout, view, ap);
    }
    if (newline) (void)fputc('\n', stdout);
}

/* LANG-35 S2: the `char *` variadic adapter. A `.m.ct` recipe cannot build a
   `va_list`, so `CharStr.print` / `CharStr.println` forward their tail here;
   the adapter measures the NUL-terminated receiver (`strlen`, through
   `ct_str_len`) and hands the kernel the newline bit. `char *` needs no format
   view of its own: `ct_str_emit` copies the measured range anyway, which is
   also what truncates an embedded `\0` exactly like C `printf`. */
static inline void ct_str_emit_cstr(const char *s, int newline, ...)
{
    va_list ap;

    va_start(ap, newline);
    ct_str_emit(s, ct_str_len(s), ap, newline);
    va_end(ap);
}

/* LANG-32 F1: the raw-byte adapter behind a compiler-expanded template
   segment. The bytes `s[0..n)` are data, never a format string: the kernel
   parses the constant `"%.*s"` and takes `n` / `s` from this adapter's
   variadic tail (the call site spells `ct_str_emit_raw(newline, n, s)`), so
   `%`, `%s` and `%n` in template text or in a `Str` / `String` value stay
   data. `newline` is the kernel's own newline bit. An embedded `\0` truncates,
   like every other stdout exit (LANG-35 §4.78); the write does not go through
   the user-facing format path and never allocates. */
static inline void ct_str_emit_raw(int newline, ...)
{
    va_list ap;

    va_start(ap, newline);
    ct_str_emit("%.*s", (int)(sizeof("%.*s") - 1), ap, newline);
    va_end(ap);
}

/* First occurrence of `needle[0..nlen)` in `s[from..slen)`; -1 when absent.
   An empty needle answers `from` inside the range, otherwise -1. */
static inline int ct_str_find_n(const char *s, int slen,
                                const char *needle, int nlen, int from)
{
    int i, j;

    if (!s || !needle) return -1;
    if (slen < 0) slen = 0;
    if (nlen < 0) nlen = 0;
    if (nlen == 0) return (from >= 0 && from <= slen) ? from : -1;
    if (from < 0) from = 0;
    for (i = from; i + nlen <= slen; i++) {
        j = 0;
        while (j < nlen && s[i + j] == needle[j]) j++;
        if (j == nlen) return i;
    }
    return -1;
}

/* Unsigned-byte lexicographic order (`strcmp` contract): -1 / 0 / 1. The old
   compare recipe compared `char`, which reversed >= 0x80 bytes on a signed
   platform; D-036 U3 corrects it to the documented contract. */
static inline int ct_str_compare_n(const char *a, int alen,
                                   const char *b, int blen)
{
    int i, n;

    if (!a) { a = ""; alen = 0; }
    if (!b) { b = ""; blen = 0; }
    if (alen < 0) alen = 0;
    if (blen < 0) blen = 0;
    n = alen < blen ? alen : blen;
    for (i = 0; i < n; i++) {
        unsigned char x = (unsigned char)a[i];
        unsigned char y = (unsigned char)b[i];
        if (x < y) return -1;
        if (x > y) return 1;
    }
    if (alen < blen) return -1;
    if (alen > blen) return 1;
    return 0;
}

/* Byte offset of `needle` in `s`, or -1 when absent. */
static inline int ct_str_find(const char *s, const char *needle)
{
    if (!s || !needle) return -1;
    return ct_str_find_n(s, ct_str_len(s), needle, ct_str_len(needle), 0);
}

/* Byte offset of `c` in `s`, or -1 when absent. */
static inline int ct_str_find_char(const char *s, int c)
{
    const char *p;

    if (!s) return -1;
    p = strchr(s, (char)c);
    if (!p) return -1;
    return (int)(p - s);
}

/* 1 when `s` starts with `prefix`, 0 otherwise. */
static inline int ct_str_starts_with(const char *s, const char *prefix)
{
    int i;

    if (!s || !prefix) return 0;
    for (i = 0; prefix[i]; i++) {
        if (s[i] != prefix[i]) return 0;
    }
    return 1;
}

/* 1 when `s` ends with `suffix`, 0 otherwise. */
static inline int ct_str_ends_with(const char *s, const char *suffix)
{
    int n;
    int m;
    int i;

    if (!s || !suffix) return 0;
    n = ct_str_len(s);
    m = ct_str_len(suffix);
    if (m > n) return 0;
    for (i = 0; i < m; i++) {
        if (s[n - m + i] != suffix[i]) return 0;
    }
    return 1;
}

/* Copy `s` into `out`; -1 when the buffer cannot hold it plus the NUL. */
static inline int ct_str_copy(const char *s, char *out, int cap)
{
    int n;
    int i;

    if (!s || !out || cap <= 0) return -1;
    n = ct_str_len(s);
    if (n + 1 > cap) return -1;
    for (i = 0; i < n; i++) {
        out[i] = s[i];
    }
    out[n] = 0;
    return 0;
}

/* Copy the half-open byte range [start, end) of `s` into `out`; -1 when the
   range is out of bounds or the buffer is too small. */
static inline int ct_str_slice_copy(const char *s, int start, int end, char *out, int cap)
{
    int n;
    int i;

    if (!s || !out || cap <= 0) return -1;
    n = ct_str_len(s);
    if (start < 0 || end < start || end > n) return -1;
    if (end - start + 1 > cap) return -1;
    for (i = start; i < end; i++) {
        out[i - start] = s[i];
    }
    out[end - start] = 0;
    return 0;
}

/* Join `a` and `b` into `out`; -1 when the buffer is too small. */
static inline int ct_str_concat(const char *a, const char *b, char *out, int cap)
{
    int na;
    int nb;
    int i;

    if (!a || !b || !out || cap <= 0) return -1;
    na = ct_str_len(a);
    nb = ct_str_len(b);
    if (na + nb + 1 > cap) return -1;
    for (i = 0; i < na; i++) {
        out[i] = a[i];
    }
    for (i = 0; i < nb; i++) {
        out[na + i] = b[i];
    }
    out[na + nb] = 0;
    return 0;
}

/* Lower-case `s` into `out`; -1 when a pointer is missing or `out` cannot hold
   `s` plus the NUL. The receiver is only read. */
static inline int ct_str_lower(const char *s, char *out, int cap)
{
    int n;
    int i;

    if (!s || !out || cap <= 0) return -1;
    n = ct_str_len(s);
    if (n + 1 > cap) return -1;
    for (i = 0; i < n; i++) {
        out[i] = (s[i] >= 'A' && s[i] <= 'Z') ? (char)(s[i] - 'A' + 'a') : s[i];
    }
    out[n] = 0;
    return 0;
}

/* Upper-case `s` into `out`; -1 when a pointer is missing or `out` cannot hold
   `s` plus the NUL. The receiver is only read. */
static inline int ct_str_upper(const char *s, char *out, int cap)
{
    int n;
    int i;

    if (!s || !out || cap <= 0) return -1;
    n = ct_str_len(s);
    if (n + 1 > cap) return -1;
    for (i = 0; i < n; i++) {
        out[i] = (s[i] >= 'a' && s[i] <= 'z') ? (char)(s[i] - 'a' + 'A') : s[i];
    }
    out[n] = 0;
    return 0;
}

/* Lexicographic comparison, the `strcmp` shape: negative, zero or positive.
   The byte order is unsigned (D-036 U3). */
static inline int ct_str_compare_cstr(const char *a, const char *b)
{
    if (!a) a = "";
    if (!b) b = "";
    return ct_str_compare_n(a, ct_str_len(a), b, ct_str_len(b));
}

/* The `memcpy` shape behind `dst.copy_from(src, n)`: exactly `n` bytes.
   Source and destination must not overlap; use `move_from` when they may. */
static inline void ct_str_copy_from(char *dst, const char *src, int n)
{
    if (!src || !dst || n <= 0) return;
    memcpy(dst, src, (size_t)n);
}

/* The `memmove` shape behind `dst.move_from(src, n)`: exactly `n` bytes,
   overlapping ranges allowed. */
static inline void ct_str_move_from(char *dst, const char *src, int n)
{
    if (!src || !dst || n <= 0) return;
    memmove(dst, src, (size_t)n);
}

/* The `memset` shape behind `dst.fill(c, n)`: exactly `n` bytes set to `c`. */
static inline void ct_str_fill(char *dst, int c, int n)
{
    if (!dst || n <= 0) return;
    memset(dst, c, (size_t)n);
}

/* The `memcmp` shape behind `a.compare_with(b, n)`: three-state, stops after
   `n` bytes. */
static inline int ct_str_compare_with(const char *a, const char *b, int n)
{
    if (!a || !b || n <= 0) return 0;
    return memcmp(a, b, (size_t)n);
}

/* The `memchr` shape behind `s.find_byte(c, n)`: pointer to the byte or NULL.
   No NUL is implied -- `n` is the whole search window. */
static inline char *ct_str_find_byte(const char *s, int c, int n)
{
    if (!s || n <= 0) return 0;
    return (char *)memchr(s, c, (size_t)n);
}

/* The `strncmp` shape behind `a.compare_prefix(b, n)`: three-state, stops at a
   NUL in either string or after `n` bytes. */
static inline int ct_str_compare_prefix(const char *a, const char *b, int n)
{
    if (!a || !b || n <= 0) return 0;
    return strncmp(a, b, (size_t)n);
}

/* Split the receiver on every byte that appears in `sep` (an empty or missing
   `sep` keeps the whole string as one field). Fields are copied NUL-terminated
   into `out`, one slot of `slot_size` bytes per field. Empty fields are kept:
   `"a,,b"` yields three fields and a trailing separator yields a trailing empty
   field. Returns the required field count; when `cap` or `slot_size` cannot
   hold every field, nothing is written. The receiver is never modified. */
static inline int ct_str_split_into(const char *s, const char *sep,
                                     char *out, int cap, int slot_size)
{
    int n;
    int fields = 1;
    int maxlen = 0;
    int curlen = 0;
    int i;
    int f = 0;
    int pos = 0;

    if (!s) return 0;
    n = ct_str_len(s);
    for (i = 0; i < n; i++) {
        if (sep && sep[0] && strchr(sep, s[i])) {
            if (curlen > maxlen) maxlen = curlen;
            curlen = 0;
            fields++;
        } else {
            curlen++;
        }
    }
    if (curlen > maxlen) maxlen = curlen;
    if (!out || slot_size <= 0 || cap < fields || maxlen + 1 > slot_size) {
        return fields;
    }
    for (i = 0; i < n; i++) {
        if (sep && sep[0] && strchr(sep, s[i])) {
            out[f * slot_size + pos] = 0;
            f++;
            pos = 0;
        } else {
            out[f * slot_size + pos] = s[i];
            pos++;
        }
    }
    out[f * slot_size + pos] = 0;
    return fields;
}

/* The C parser behind `s.to_int()`: 0 for a missing receiver, otherwise exactly
   `atoi` (no error report; overflow is the C library's undefined behaviour). */
static inline int ct_str_to_int(const char *s)
{
    if (!s) return 0;
    return atoi(s);
}

/* The C parser behind `s.to_double()`: `atof`, 0 for a missing receiver. */
static inline double ct_str_to_double(const char *s)
{
    if (!s) return 0.0;
    return atof(s);
}


/* Parsing with an error report. Each returns 0 and writes `out` on success;
   -1 on a NULL/empty receiver, a missing out pointer, trailing non-blank text,
   a leading '-' for the unsigned form, or a range error (ERANGE from the
   strto* family). Leading and trailing whitespace are allowed; the value is
   not written on failure. Unlike `to_int`/`to_double`, these never silently
   return 0. */
static inline int ct_str_only_blank_after(const char *end)
{
    if (!end) return 0;
    while (*end == ' ' || *end == '\t' || *end == '\n' ||
           *end == '\r' || *end == '\f' || *end == '\v') {
        end++;
    }
    return *end == 0;
}

static inline int ct_str_has_leading_minus(const char *s)
{
    while (*s == ' ' || *s == '\t' || *s == '\n' ||
           *s == '\r' || *s == '\f' || *s == '\v') {
        s++;
    }
    return *s == '-';
}
static inline int ct_str_parse_long(const char *s, long *out)
{
    char *end;
    long value;

    if (!s || !*s || !out) return -1;
    CT_STR_ERRNO_CLEAR();
    value = strtol(s, &end, 10);
    if (CT_STR_ERRNO == ERANGE || end == s || !ct_str_only_blank_after(end)) return -1;
    *out = value;
    return 0;
}

static inline int ct_str_parse_long_long(const char *s, long long *out)
{
    char *end;
    long long value;

    if (!s || !*s || !out) return -1;
    CT_STR_ERRNO_CLEAR();
    value = strtoll(s, &end, 10);
    if (CT_STR_ERRNO == ERANGE || end == s || !ct_str_only_blank_after(end)) return -1;
    *out = value;
    return 0;
}

static inline int ct_str_parse_unsigned_long(const char *s, unsigned long *out)
{
    char *end;
    unsigned long value;

    if (!s || !*s || !out || ct_str_has_leading_minus(s)) return -1;
    CT_STR_ERRNO_CLEAR();
    value = strtoul(s, &end, 10);
    if (CT_STR_ERRNO == ERANGE || end == s || !ct_str_only_blank_after(end)) return -1;
    *out = value;
    return 0;
}

static inline int ct_str_parse_real(const char *s, double *out)
{
    char *end;
    double value;

    if (!s || !*s || !out) return -1;
    CT_STR_ERRNO_CLEAR();
    value = strtod(s, &end);
    if (CT_STR_ERRNO == ERANGE || end == s || !ct_str_only_blank_after(end)) return -1;
    *out = value;
    return 0;
}


/* Byte offset of the last `c`, or -1 when absent (strrchr). */
static inline int ct_str_reverse_find_char(const char *s, int c)
{
    const char *p;

    if (!s) return -1;
    p = strrchr(s, c);
    if (!p) return -1;
    return (int)(p - s);
}

/* ASCII case-insensitive compare; NULL is treated as the empty string, like
   `compare`. The fold is written out (D-036 D5.3): no <strings.h>, no POSIX
   feature macro, deterministic for bytes >= 0x80. */
static inline int ct_str_compare_ignore_case(const char *a, const char *b)
{
    int i;

    if (!a) a = "";
    if (!b) b = "";
    for (i = 0;; i++) {
        unsigned char x = (unsigned char)a[i];
        unsigned char y = (unsigned char)b[i];
        if (x >= 'A' && x <= 'Z') x = (unsigned char)(x - 'A' + 'a');
        if (y >= 'A' && y <= 'Z') y = (unsigned char)(y - 'A' + 'a');
        if (x != y) return x < y ? -1 : 1;
        if (x == 0) return 0;
    }
}

/* strspn: length of the leading run made only of bytes in `accept`. */
static inline int ct_str_span_of(const char *s, const char *accept)
{
    if (!s || !accept) return -1;
    return (int)strspn(s, accept);
}

/* strcspn: length of the leading run with no byte from `reject`. */
static inline int ct_str_span_not_of(const char *s, const char *reject)
{
    if (!s || !reject) return -1;
    return (int)strcspn(s, reject);
}

/* strpbrk as an offset; -1 when no byte from `accept` occurs. */
static inline int ct_str_find_any(const char *s, const char *accept)
{
    const char *p;
    if (!s || !accept) return -1;
    p = strpbrk(s, accept);
    return p ? (int)(p - s) : -1;
}

/* strcoll: locale-dependent ordering; the sign is all that is specified. */
static inline int ct_str_compare_locale(const char *a, const char *b)
{
    if (!a) a = "";
    if (!b) b = "";
    return strcoll(a, b);
}

/* strxfrm: write the locale transform; -1 when `cap` is too small. */
static inline int ct_str_transform_locale(const char *s, char *out, int cap)
{
    size_t n;
    if (!s || !out || cap <= 0) return -1;
    n = strxfrm(out, s, (size_t)cap);
    return n >= (size_t)cap ? -1 : (int)n;
}



/* -------------------------------------------------------------------------
 * LANG-37: the template sink and the pure write exits.
 *
 * The append family grows an owning `struct String` payload in place. The
 * shim is included before the generated type definitions, so it cannot name
 * `struct String`; it reads/writes the one handle through a same-layout
 * mirror with memcpy (no aliasing assumption, no extra include, no `.m.ct`).
 * `ct_str_alloc` creates the block (String unit); an append reallocs the
 * whole `hdr + payload` block, so `refs`/`aux` and `ct_str_live` are
 * untouched -- only the payload grows. An OOM leaves `dst` byte-identical and
 * answers -1; the generated sequence then keeps the already-built prefix.
 * ---------------------------------------------------------------------- */
struct ct_str_append_view { char *ptr; int len; };
struct ct_str_append_hdr { int refs; int aux; };

static inline int ct_str_append(void *dst, const char *p, int n)
{
    struct ct_str_append_view d;
    struct ct_str_append_hdr *h;
    struct ct_str_append_hdr *nh;
    size_t need;

    if (!dst) return -1;
    if (n < 0) n = 0;
    memcpy(&d, dst, sizeof d);
    if (!d.ptr) return -1;
    h = (struct ct_str_append_hdr *)((char *)d.ptr - sizeof *h);
    need = sizeof *h + (size_t)d.len + (size_t)n + 1;
    nh = (struct ct_str_append_hdr *)realloc(h, need);
    if (!nh) return -1;
    d.ptr = (char *)(nh + 1);
    if (n > 0 && p) memcpy(d.ptr + d.len, p, (size_t)n);
    d.len += n;
    d.ptr[d.len] = 0;
    memcpy(dst, &d, sizeof d);
    return 0;
}


static inline int ct_str_append_int(void *dst, long v)
{
    char buf[32];
    int n;

    n = snprintf(buf, sizeof buf, "%ld", v);
    if (n < 0 || (size_t)n >= sizeof buf) return -1;
    return ct_str_append(dst, buf, n);
}

static inline int ct_str_append_bool(void *dst, int v)
{
    if (v) return ct_str_append(dst, "true", 4);
    return ct_str_append(dst, "false", 5);
}

/* Write `p[0..n)` to an opaque stream (`FILE *` internally); `newline` adds
   exactly one '\n'. The bytes are data: no `%` parsing. A NULL stream is a
   no-op, and errors are ignored like `print`. */
static inline void ct_str_write(void *out, const char *p, int n, int newline)
{
    FILE *f;

    if (!out) return;
    f = (FILE *)out;
    if (n < 0) n = 0;
    if (p && n > 0) (void)fwrite(p, 1, (size_t)n, f);
    if (newline) (void)fputc('\n', f);
}

static inline void *ct_str_stdout(void)
{
    return (void *)stdout;
}

static inline void *ct_str_stderr(void)
{
    return (void *)stderr;
}


/* LANG-37/CharStr: write a NUL-terminated receiver as raw data (no % parsing). */
static inline void ct_str_write_cstr(void *out, const char *s, int newline)
{
    ct_str_write(out, s, ct_str_len(s), newline);
}

#endif
