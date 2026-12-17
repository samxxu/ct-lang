/* The hand-written reference for A2: byte-for-byte the same sequence as
   prog.ct, so the two disassemblies are like-for-like. Same object kind
   (`volatile` global), same order, same widths, same bit ops. */

static volatile unsigned int g_reg;

int a2_sequence(unsigned int v)
{
    g_reg = v;
    g_reg = g_reg | 0x100u;
    g_reg = g_reg & ~1u;
    return (int)(g_reg & 0xFFu);
}
