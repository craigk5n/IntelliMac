/*
 * emu_core.c — Emulator lifecycle functions for jzintMacUI
 *
 * Implements the public API declared in emulator_core.h.
 * Delegates to jzintv_entry_point() for the actual emulation.
 */

#include "../jzintv/config.h"
#include "cfg/cfg.h"
#include "emulator_core.h"

/* jzIntv's main entry point when compiled with USE_AS_BACKEND */
extern int jzintv_entry_point(int argc, char *argv[]);

/* The global config struct defined in jzintv.c */
extern cfg_t intv;

int emu_init(void)
{
    return 0;
}

int emu_load_rom(const char *rom_path, const char *bios_path)
{
    UNUSED(rom_path);
    UNUSED(bios_path);
    return 0;
}

int emu_run(int argc, char *argv[])
{
    fprintf(stderr, "emu_core: calling jzintv_entry_point with %d args\n", argc);
    fflush(stderr);
    int result = jzintv_entry_point(argc, argv);
    fprintf(stderr, "emu_core: jzintv_entry_point returned %d\n", result);
    return result;
}

void emu_request_stop(void)
{
    intv.do_exit = 1;
}

void emu_request_pause(void)
{
    intv.do_pause = !intv.do_pause;
}

void emu_request_reset(void)
{
    intv.do_reset = 2;
}

void emu_shutdown(void)
{
    /* Cleanup handled by jzintv_entry_point return */
}
