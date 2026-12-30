/*
 * TEST-25: white-box unit tests for the Emitter slice functions.
 *
 * `em_expr_num` is one of the PH-88 per-kind emitter slices;
 * `ct_EmitMapTextNs::clean_type_text` and `ct_EmitMapTextNs::recipe_callee_text`
 * are the pool-text helpers the static-map path uses (SH-94 S1 moved them to
 * EmitterMapText; S1a-0 C2p-8 removed their fixed 160-byte output rows);
 * REF-3 O6 moved `em_expr_num` behind the `ct_EmitExprKind` writer object, so
 * the harness enters through the exported `emit_expr` dispatcher (the same
 * path a real expression takes) after `ct_emit_Emitter_writers_init` injects the
 * writer objects; `EmitWriters.o` is linked normally.
 * `Emitter.c` is still included for `ct_emit_EmitBind_get()` (the L0 test/unit
 * recipe). The harness only touches the two fields each helper reads
 * (`arena`, `out`), never the build driver.
 *
 * Run via test/ast/test25_unit.sh (which passes the generated source tree).
 */

#include <stdio.h>
#include <string.h>

/* R2-5: Arena is opaque in the public header; the white-box harness
   includes its definition unit for the layout, and test25_unit.sh drops
   Arena.o from the link line (included, not linked twice). */
#include "Arena.c"

#include "Emitter.c"

#include "EmitWriters.h"

static int g_checks;
static int g_failed;

static void eq_str(const char *what, const char *got, const char *want)
{
    g_checks++;
    if (strcmp(got, want) != 0) {
        g_failed++;
        printf("  FAIL %s: got \"%s\", want \"%s\"\n", what, got, want);
    }
}

int main(void)
{
    struct ast_Arena arena;
    struct ast_Node nodes[4];
    struct emit_Emitter em;
    char line[256];

    memset(&arena, 0, sizeof arena);
    memset(nodes, 0, sizeof nodes);
    arena.nodes = nodes;
    arena.nnode = 4;

    /* S1a-0 C2n-2: a Node row is an intern pool pointer now. The harness
       builds nodes by hand, so every row starts on the empty text (the
       zero-filled array used to spell that; a NULL pointer would crash a
       read). */
    {
        int init_i;
        for (init_i = 0; init_i < 4; init_i++) {
            nodes[init_i].text = "";
            nodes[init_i].text2 = "";
            nodes[init_i].text3 = "";
            nodes[init_i].text4 = "";
        }
    }
    /* SH-209 DG-09: the emitter singleton lives in EmitBind::get()'s
     * function-local static; copy it out of the generated accessor. */
    em = *ct_emit_EmitBind_get();
    em.env.arena = &arena;
    em.env.out = tmpfile();
    if (!em.env.out) {
        printf("  FAIL could not open a temporary sink\n");
        return 1;
    }

    /* ---- em_expr_num: value followed by the normalised suffix ---- */
    /* REF-3 O6: `ct_emit_Emitter_writers_init` is the injection point the writer
       objects need; `emit_expr` then dispatches N_NUM (8, the
       `EmitWriters.h.ct` define) to the `ct_EmitExprKind` slice. */
    ct_emit_Emitter_writers_init(&em);
    nodes[0].kind = 8;              /* N_NUM */
    nodes[0].num = 42;
    nodes[0].text = "UL";
    if (ct_emit_Emitter_emit_expr(&em, 0) != 0) {
        printf("  FAIL em_expr_num returned non-zero\n");
        g_failed++;
    } else {
        g_checks++;
        rewind(em.env.out);
        if (!fgets(line, sizeof line, em.env.out)) line[0] = 0;
        eq_str("em_expr_num", line, "42UL");
    }

    /* ---- map_clean_type: drop the array dimensions and trailing blanks ---- */
    /* S1a-0 C2p-8: the helper answers a pool text instead of filling a row. */
    eq_str("map_clean_type array", ct_emit_EmitMapTextNs_clean_type_text("char a[32]"), "char a");
    eq_str("map_clean_type trailing blanks", ct_emit_EmitMapTextNs_clean_type_text("int  [3]"), "int");
    eq_str("map_clean_type plain", ct_emit_EmitMapTextNs_clean_type_text("struct Point"), "struct Point");

    /* ---- map_recipe_callee: the leading identifier of a recipe ---- */
    eq_str("map_recipe_callee leading space", ct_emit_EmitMapTextNs_recipe_callee_text("  atoi(s)"), "atoi");
    eq_str("map_recipe_callee underscores", ct_emit_EmitMapTextNs_recipe_callee_text("snprintf(dst, n)"), "snprintf");
    eq_str("map_recipe_callee non-identifier", ct_emit_EmitMapTextNs_recipe_callee_text("(nan)"), "");

    fclose(em.env.out);
    printf("unit-emitter: %d checks, %d failed\n", g_checks, g_failed);
    return g_failed ? 1 : 0;
}
