/* ESP32 freestanding: code in IRAM, data in DRAM, no flash cache, no libc */
ENTRY(entry)

MEMORY
{
    iram  (rx)  : ORIGIN = 0x40080000, LENGTH = 128K
    dram  (rwx) : ORIGIN = 0x3FFB0000, LENGTH = 192K
}

SECTIONS
{
    .iram : ALIGN(4)
    {
        *(.entry.literal .entry.literal.*)
        KEEP(*(.entry.text))
        *(.literal .literal.*)
        *(.text .text.*)
    } > iram

    .dram : ALIGN(4)
    {
        _dram_start = .;
        *(.rodata .rodata.*)
        *(.data .data.*)
        . = ALIGN(4);
        _dram_end = .;
    } > dram

    .bss : ALIGN(4)
    {
        _bss_start = .;
        *(.bss .bss.* COMMON)
        . = ALIGN(4);
        _bss_end = .;
    } > dram
}
