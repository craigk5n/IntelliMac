/*
 * stubs.c — Stubs for functions not needed in jzintMacUI
 *
 * Provides no-op implementations for SDL functions, platform-specific
 * code, and optional subsystems that aren't relevant for our GUI frontend.
 */

#include "../jzintv/config.h"

/* ======================================================================== */
/*  SDL_Delay — called by plat_delay() in plat_lib.c                       */
/* ======================================================================== */
void SDL_Delay(unsigned int ms)
{
    if (ms > 0)
    {
        struct timespec ts;
        ts.tv_sec  = ms / 1000;
        ts.tv_nsec = (ms % 1000) * 1000000L;
        nanosleep(&ts, NULL);
    }
}

/* ======================================================================== */
/*  pad_cgc_linux_init — CGC controller hardware (not available on macOS)   */
/* ======================================================================== */
int pad_cgc_linux_init(void *pad, int num)
{
    UNUSED(pad);
    UNUSED(num);
    return -1;
}

/* ======================================================================== */
/*  Symtab stubs — symbol table used by debugger, not needed for gameplay   */
/* ======================================================================== */
typedef void* symtab_t;

symtab_t symtab_create(void)
{
    return NULL;
}

void symtab_destroy(symtab_t st)
{
    UNUSED(st);
}

int symtab_defsym(symtab_t st, const char *sym, unsigned int addr)
{
    UNUSED(st);
    UNUSED(sym);
    UNUSED(addr);
    return 0;
}

const char *symtab_getsym(symtab_t st, unsigned int addr)
{
    UNUSED(st);
    UNUSED(addr);
    return NULL;
}

unsigned int symtab_getaddr(symtab_t st, const char *sym)
{
    UNUSED(st);
    UNUSED(sym);
    return 0;
}

int symtab_grep_for_symbol(symtab_t st, const char *pattern,
                            const char **result, int max_results)
{
    UNUSED(st);
    UNUSED(pattern);
    UNUSED(result);
    UNUSED(max_results);
    return 0;
}
