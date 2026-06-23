/*
 * gfx_bridge.c — Graphics backend for jzintMacUI
 *
 * Replaces gfx_sdl2.c. Instead of rendering to an SDL window, this
 * backend copies the 160x200 framebuffer to a shared buffer and
 * notifies the Swift layer via a callback.
 */

#include "../jzintv/config.h"
#include "periph/periph.h"
#include "gfx/gfx.h"
#include "emulator_core.h"
#include <string.h>
#include <stdlib.h>

/* Intellivision palette — 16 colors in RGBA8888 */
static const uint32_t intv_palette[16] = {
    0x000000FF, /* Black       */
    0x0032D6FF, /* Blue        */
    0xFF3200FF, /* Red         */
    0xC8D682FF, /* Tan         */
    0x00780AFF, /* Dark Green  */
    0x00A720FF, /* Green       */
    0xFAEA27FF, /* Yellow      */
    0xFFFCFFFF, /* White       */
    0xA7A8A8FF, /* Grey        */
    0x5ACBFFFF, /* Cyan        */
    0xFFA600FF, /* Orange      */
    0x3C5800FF, /* Brown       */
    0xFF3278FF, /* Pink        */
    0xC8D6FFFF, /* Light Blue  */
    0x00780AFF, /* Yellow Green */
    0xC81450FF, /* Purple      */
};

/* Private state for our gfx backend */
struct gfx_pvt_t
{
    uint8_t     *rgba_buf;       /* RGBA8888 framebuffer for Swift */
    int         scr_w, scr_h;    /* Screen dimensions */
};

/* Frame callback set by Swift */
static emu_frame_callback_t g_frame_callback = NULL;

void emu_set_frame_callback(emu_frame_callback_t callback)
{
    g_frame_callback = callback;
}

/* ======================================================================== */
/*  GFX_TICK_CORE_BRIDGE -- No-op tick_core (replaces SDL scaler)           */
/* ======================================================================== */
LOCAL void gfx_tick_core_bridge(gfx_t *gfx)
{
    UNUSED(gfx);
    /* No scaling needed — we deliver the raw 160x200 buffer to Swift,
       which handles scaling via Metal. */
}

/* ======================================================================== */
/*  GFX_INIT          -- Initializes the gfx backend                        */
/* ======================================================================== */
int gfx_init(gfx_t *gfx, int x, int y, int bpp, int flgs, int verbose)
{
    gfx_pvt_p pvt;

    UNUSED(x);
    UNUSED(y);
    UNUSED(bpp);
    UNUSED(flgs);
    UNUSED(verbose);

    pvt = CALLOC(struct gfx_pvt_t, 1);
    if (!pvt) return -1;

    pvt->scr_w = EMU_FRAME_WIDTH;
    pvt->scr_h = EMU_FRAME_HEIGHT;

    pvt->rgba_buf = (uint8_t *)calloc(EMU_FRAME_WIDTH * EMU_FRAME_HEIGHT * 4, 1);
    if (!pvt->rgba_buf)
    {
        free(pvt);
        return -1;
    }

    gfx->pvt = pvt;

    /* Allocate the 160x200 8bpp video buffer jzIntv writes to */
    gfx->vid = (uint_8 *)calloc(EMU_FRAME_WIDTH * EMU_FRAME_HEIGHT, 1);
    if (!gfx->vid)
    {
        free(pvt->rgba_buf);
        free(pvt);
        return -1;
    }

    /* Set tick_core to our no-op scaler */
    gfx->tick_core = gfx_tick_core_bridge;

    /* Register as a peripheral — MUST set tick to gfx_tick_common,
       not NULL. periph_tick() calls this as a function pointer. */
    gfx->periph.read      = NULL;
    gfx->periph.write     = NULL;
    gfx->periph.peek      = NULL;
    gfx->periph.poke      = NULL;
    gfx->periph.tick       = gfx_tick_common;
    gfx->periph.min_tick   = 14934;  /* One frame's worth of CPU cycles */
    gfx->periph.max_tick   = 14934;
    gfx->periph.addr_base  = 0;
    gfx->periph.addr_mask  = 0;

    /* Zero frame counters */
    gfx->drop_frame        = 0;
    gfx->dropped_frames    = 0;
    gfx->tot_frames        = 0;
    gfx->tot_dropped_frames = 0;
    gfx->dirty             = 0;
    gfx->b_dirty           = 0;
    gfx->hidden            = 0;

    fprintf(stderr, "gfx_bridge: init OK (vid=%p, pvt=%p, tick=%p)\n",
            (void*)gfx->vid, (void*)gfx->pvt, (void*)gfx->periph.tick);
    return 0;
}

/* ======================================================================== */
/*  GFX_TICK_COMMON   -- Called each frame to convert and deliver pixels     */
/* ======================================================================== */
uint_32 gfx_tick_common(periph_p p, uint_32 len)
{
    gfx_t *gfx = (gfx_t *)p;

    /* Handle frame drops (speed control) */
    if (gfx->drop_frame)
    {
        gfx->drop_frame--;
        gfx->dropped_frames++;
        gfx->tot_dropped_frames++;
        return len;
    }

    gfx->tot_frames++;

    if (gfx->dirty && gfx->pvt && gfx->vid)
    {
        /* Convert 8bpp indexed to RGBA8888 */
        uint8_t *rgba = gfx->pvt->rgba_buf;
        uint8_t *vid  = gfx->vid;
        int pixels = EMU_FRAME_WIDTH * EMU_FRAME_HEIGHT;

        for (int i = 0; i < pixels; i++)
        {
            uint32_t color = intv_palette[vid[i] & 0x0F];
            rgba[i * 4 + 0] = (color >> 24) & 0xFF; /* R */
            rgba[i * 4 + 1] = (color >> 16) & 0xFF; /* G */
            rgba[i * 4 + 2] = (color >>  8) & 0xFF; /* B */
            rgba[i * 4 + 3] = (color >>  0) & 0xFF; /* A */
        }

        if (g_frame_callback)
        {
            g_frame_callback(rgba, EMU_FRAME_WIDTH, EMU_FRAME_HEIGHT);
        }

        gfx->dirty = 0;
    }

    return len;
}

void gfx_vid_enable(gfx_t *gfx, int enabled)
{
    UNUSED(gfx);
    UNUSED(enabled);
}

void gfx_set_bord(gfx_t *gfx, int bord)
{
    UNUSED(gfx);
    UNUSED(bord);
}

int gfx_set_title(gfx_t *gfx, const char *title)
{
    UNUSED(gfx);
    UNUSED(title);
    return 0;
}

void gfx_scrshot(uint_8 *scr)
{
    UNUSED(scr);
}

void gfx_movieupd(gfx_t *gfx)
{
    UNUSED(gfx);
}

void gfx_toggle_windowed(gfx_t *gfx, int quiet)
{
    UNUSED(gfx);
    UNUSED(quiet);
}

int gfx_force_windowed(gfx_t *gfx, int quiet)
{
    UNUSED(gfx);
    UNUSED(quiet);
    return 0;
}
