/*
 * joy_bridge.c — Joystick stub for jzintMacUI
 *
 * Replaces joy.c. Physical gamepad support will be added via
 * Game Controller framework in Phase 4.
 */

#include "../jzintv/config.h"
#include "joy/joy.h"

joy_t *joy = NULL;
int    joy_cnt = 0;

int joy_init(int num_joy, char *cfg[])
{
    UNUSED(num_joy);
    UNUSED(cfg);
    joy_cnt = 0;
    return 0;
}

void joy_dtor(void)
{
    joy_cnt = 0;
}
