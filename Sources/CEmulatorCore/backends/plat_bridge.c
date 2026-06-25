/*
 * plat_bridge.c — Platform initialization for IntelliMac
 *
 * Replaces plat_sdl.c. Provides platform init without SDL dependency.
 */

#include "../jzintv/config.h"
#include "plat/plat.h"

/* ======================================================================== */
/*  PLAT_INIT -- Platform-specific initialization. Returns 0 on success.    */
/* ======================================================================== */
int plat_init(void)
{
    /* No SDL to initialize. All platform setup is handled by the Swift app. */
    return 0;
}
