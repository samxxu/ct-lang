/* Stack measurement surface for the Ct probe. Kept in C so the linker symbols
   (_estack / _ebss) stay on this side of the boundary. */
void stack_paint(void);
unsigned int stack_used(void);
