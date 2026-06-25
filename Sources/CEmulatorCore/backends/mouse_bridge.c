/*
 * mouse_bridge.c — Mouse stub for IntelliMac
 *
 * Replaces mouse.c. jzIntv's mouse support was experimental and
 * SDL-dependent. We provide no-op stubs.
 */

#include "../jzintv/config.h"

/* Stub out the mouse functions. The header references SDL_Event which
   we don't have, so we provide the functions without including mouse.h. */

void mouse_pump(int *ev_updn, unsigned int *ev_num)
{
    if (ev_updn) *ev_updn = 0;
    if (ev_num)  *ev_num  = 0;
}
