/*
 * TEST-25: white-box unit tests for the TypeCheck slice functions.
 *
 * ct-ast is Ct source and its slice helpers are `static` inside one emitted
 * unit, so the only way to reach them is the L0 recipe: include the generated
 * translation unit itself. SH-126 B2 moved the `tc_expr_*` helpers into
 * `TypeInfer.c`, so that is the unit this harness includes. `selfhost/
 * check-ast.sh` builds the C tree first and `test/ast/test25_unit.sh` compiles
 * this file with that tree on `-I`, linking every other unit normally (the
 * included one is omitted from the objects).
 *
 * The three helpers below are the pilot named by TEST-25 (`tc_expr_*` and the
 * shared type key): each is a pure function of one arena node, except
 * `type_key_text`, which is already `pub` and is here as the spelling oracle
 * the whole type layer compares with.
 *
 * REF-3c O7.2: `tc_expr_num` / `tc_expr_fnum` are `ct_TypeInferNode` static
 * methods now, so the direct-call symbols carry the companion prefix
 * (`ct_semantics_ct_TypeInferNode_*`); the parameters are unchanged.
 *
 * Run directly (from the repo root, after a ct-ast build):
 *   cc -Wall -Wextra -std=c99 -I <generated-src> test/ast/test25_unit_typecheck.c \
 *      the generated-src objects ... (minus TypeCheck.c and main.c)
 *
 * no gtest, no framework: the same `checks / failed` shape as test/unit.
 */

#include <stdio.h>
#include <string.h>

/* R2-5: Arena is opaque in the public header; the white-box harness
   includes its definition unit for the layout, and test25_unit.sh drops
   Arena.o from the link line (included, not linked twice). */
#include "Arena.c"

#include "TypeInfer.c"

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

static void eq_int(const char *what, long got, long want)
{
    g_checks++;
    if (got != want) {
        g_failed++;
        printf("  FAIL %s: got %ld, want %ld\n", what, got, want);
    }
}

int main(void)
{
    struct ast_Arena arena;
    struct ast_Node nodes[8];
    struct semantics_TypeCheck tc;
    char out[256];

    memset(&arena, 0, sizeof arena);
    memset(nodes, 0, sizeof nodes);
    arena.nodes = nodes;
    arena.nnode = 8;

    /* S1a-0 C2n-2: a Node row is an intern pool pointer now. The harness
       builds nodes by hand, so every row starts on the empty text (the
       zero-filled array used to spell that; a NULL pointer would crash a
       read). */
    {
        int init_i;
        for (init_i = 0; init_i < 8; init_i++) {
            nodes[init_i].text = "";
            nodes[init_i].text2 = "";
            nodes[init_i].text3 = "";
            nodes[init_i].text4 = "";
        }
    }
    memset(&tc, 0, sizeof tc);
    tc.arena = &arena;

    /* ---- ct_semantics_ct_TypeInferNode_tc_expr_num: the normalised suffix picks the C type ---- */
    nodes[0].text = "";
    ct_semantics_ct_TypeInferNode_tc_expr_num(&tc, 0, out, sizeof out);
    eq_str("ct_semantics_ct_TypeInferNode_tc_expr_num no suffix", out, "int");
    nodes[1].text = "U";
    ct_semantics_ct_TypeInferNode_tc_expr_num(&tc, 1, out, sizeof out);
    eq_str("ct_semantics_ct_TypeInferNode_tc_expr_num U", out, "unsigned");
    nodes[2].text = "L";
    ct_semantics_ct_TypeInferNode_tc_expr_num(&tc, 2, out, sizeof out);
    eq_str("ct_semantics_ct_TypeInferNode_tc_expr_num L", out, "long");
    nodes[3].text = "UL";
    ct_semantics_ct_TypeInferNode_tc_expr_num(&tc, 3, out, sizeof out);
    eq_str("ct_semantics_ct_TypeInferNode_tc_expr_num UL", out, "unsigned long");
    nodes[4].text = "LL";
    ct_semantics_ct_TypeInferNode_tc_expr_num(&tc, 4, out, sizeof out);
    eq_str("ct_semantics_ct_TypeInferNode_tc_expr_num LL", out, "long long");
    nodes[5].text = "ULL";
    ct_semantics_ct_TypeInferNode_tc_expr_num(&tc, 5, out, sizeof out);
    eq_str("ct_semantics_ct_TypeInferNode_tc_expr_num ULL", out, "unsigned long long");
    /* the buffer is bounded: a cap that cannot hold "unsigned long" refuses */
    eq_int("ct_semantics_ct_TypeInferNode_tc_expr_num cap", ct_semantics_ct_TypeInferNode_tc_expr_num(&tc, 3, out, 4), -1);

    /* ---- tc_expr_fnum: the literal's suffix picks the float type ---- */
    nodes[0].text = "1.5";
    ct_semantics_ct_TypeInferNode_tc_expr_fnum(&tc, 0, out, sizeof out);
    eq_str("tc_expr_fnum plain", out, "double");
    nodes[1].text = "1.5f";
    ct_semantics_ct_TypeInferNode_tc_expr_fnum(&tc, 1, out, sizeof out);
    eq_str("tc_expr_fnum f", out, "float");
    nodes[2].text = "1.5L";
    ct_semantics_ct_TypeInferNode_tc_expr_fnum(&tc, 2, out, sizeof out);
    eq_str("tc_expr_fnum L", out, "long double");

    /* ---- type_key_text: one canonical spelling for the type-host lookup ---- */
    eq_str("type_key const char *", ct_semantics_ct_TypeCheckNs_type_key_text("const char *"), "char*");
    eq_str("type_key unsigned int", ct_semantics_ct_TypeCheckNs_type_key_text("unsigned int"), "unsigned");
    eq_str("type_key long int", ct_semantics_ct_TypeCheckNs_type_key_text("long int"), "long");
    eq_str("type_key const volatile", ct_semantics_ct_TypeCheckNs_type_key_text("const volatile int"), "int");
    eq_str("type_key collapses whitespace", ct_semantics_ct_TypeCheckNs_type_key_text("struct  Foo *"), "structFoo*");

    printf("unit-typecheck: %d checks, %d failed\n", g_checks, g_failed);
    return g_failed ? 1 : 0;
}
