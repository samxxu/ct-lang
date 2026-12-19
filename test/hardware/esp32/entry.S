    .section .entry.text, "ax"
    .global  entry
entry:
    movi  a1, 0x3FFE0000        /* 自设栈顶：可用 DRAM 上沿 */
    call0 main
1:  j     1b
