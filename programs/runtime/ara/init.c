// Ara's crt0.S calls the weak hook rvtest_init() before main (in M-mode, with
// the stack set up). It does not clear .bss, so do that here: C programs (e.g.
// Embench) rely on zero-initialised globals.
extern char __bss_start[], __bss_end[];

void rvtest_init(void) {
  for (volatile char *p = __bss_start; p < __bss_end; p++)
    *p = 0;
}
