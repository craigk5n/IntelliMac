/*
 * event_bridge.c — Event/input backend for IntelliMac
 *
 * Replaces event_sdl.c. Instead of polling SDL events, this backend
 * accepts input injection from the Swift layer via emu_inject_input().
 *
 * Input injection uses cfg_event_action[] (from mapping.c) to directly
 * modify pad_t words, bypassing the keyboard→event mapping layer.
 */

#include "../jzintv/config.h"
#include "sdl.h"
#include "periph/periph.h"
#include "pads/pads.h"
#include "event/event.h"
#include "event/event_tbl.h"
#include "cp1600/cp1600.h"
#include "cp1600/emu_link.h"
#include "cfg/mapping.h"
#include "emulator_core.h"
#include <string.h>
#include <stdlib.h>

/* ======================================================================== */
/*  Private event state                                                     */
/* ======================================================================== */

struct evt_pvt_t
{
    uint_32 half_combos;
    uint_32 full_combos;
    uint_32 allocated_combos;

    uint_32 combo_event[64][2];
    int     combo_event_cnt;

    uint_32 combo_pairs[32][2];

    uint_32 in_combo[(EVENT_COMBO0 + 31) >> 5];
    uint_32 key_dn  [(EVENT_COMBO0 + 31) >> 5];
};

uint_32 event_count = 0;

/* ======================================================================== */
/*  EMU_INJECT_INPUT -- Called from Swift to inject controller input         */
/*                                                                          */
/*  Looks up the action name (e.g., "PD0L_KP1") in cfg_event_action[]      */
/*  and directly applies the AND/OR masks to the target pad word.           */
/*  This bypasses the keyboard event system entirely.                       */
/* ======================================================================== */
void emu_inject_input(const char *event_name, int pressed)
{
    extern cfg_evtact_t cfg_event_action[];
    extern int          cfg_event_action_cnt;
    int i;

    if (!event_name) return;

    for (i = 0; i < cfg_event_action_cnt; i++)
    {
        if (cfg_event_action[i].name &&
            strcmp(cfg_event_action[i].name, event_name) == 0)
        {
            v_uint_32 *word = cfg_event_action[i].word;
            if (!word) return;

            int ud = pressed ? DOWN : UP;
            *word = (*word & cfg_event_action[i].and_mask[ud])
                           | cfg_event_action[i].or_mask[ud];
            event_count++;
            return;
        }
    }
}

/* ======================================================================== */
/*  EVENT_INIT       -- Initializes the Event subsystem                     */
/* ======================================================================== */
int event_init(event_t *event, int enable_mouse)
{
    int i;

    UNUSED(enable_mouse);

    memset(event, 0, sizeof(event_t));

    /* Allocate private structure */
    event->pvt = CALLOC(evt_pvt_t, 1);
    if (!event->pvt) return -1;

    /* Allocate mask tables for 4 keyboard maps */
    for (i = 0; i < 4; i++)
    {
        event->mask_tbl[i] = CALLOC(event_mask_t, EVENT_LAST);
        if (!event->mask_tbl[i]) return -1;
    }

    event->max_event = EVENT_LAST - 1;

    /* Set up as a peripheral */
    event->periph.read      = NULL;
    event->periph.write     = NULL;
    event->periph.peek      = NULL;
    event->periph.poke      = NULL;
    event->periph.tick       = event_tick;
    event->periph.min_tick   = 0;
    event->periph.max_tick   = ~0U;
    event->periph.addr_base  = 0;
    event->periph.addr_mask  = 0;

    return 0;
}

/* ======================================================================== */
/*  EVENT_TICK       -- Processes pending events (no-op in bridge mode,     */
/*                      since emu_inject_input writes pad bits directly)    */
/* ======================================================================== */
uint_32 event_tick(periph_p p, uint_32 len)
{
    event_t *event = (event_t *)p;

    /* Handle keyboard map change */
    if (event->change_kbd != event->cur_kbd)
    {
        event->prv_kbd = event->cur_kbd;
        event->cur_kbd = event->change_kbd;
    }

    return len;
}

/* ======================================================================== */
/*  EVENT_MAP        -- Maps an event to a particular AND/OR mask set       */
/* ======================================================================== */
int event_map
(
    event_t     *event,
    const char  *name,
    int         map_num,
    v_uint_32   *word,
    uint_32     and_mask[2],
    uint_32     or_mask[2]
)
{
    int ev_num;
    extern const int event_name_count;
    int i;

    if (!event || !name) return -1;
    if (map_num < 0 || map_num > 3) return -1;

    /* Look up the event name in the event_names table */
    ev_num = -1;
    for (i = 0; i < event_name_count; i++)
    {
        if (event_names[i].name && strcmp(event_names[i].name, name) == 0)
        {
            ev_num = (int)event_names[i].event_num;
            break;
        }
    }
    if (ev_num < 0 || ev_num >= (int)EVENT_LAST) return -1;

    event->mask_tbl[map_num][ev_num].word = word;

    if (and_mask)
    {
        event->mask_tbl[map_num][ev_num].and_mask[UP]   = and_mask[UP];
        event->mask_tbl[map_num][ev_num].and_mask[DOWN] = and_mask[DOWN];
    }

    if (or_mask)
    {
        event->mask_tbl[map_num][ev_num].or_mask[UP]    = or_mask[UP];
        event->mask_tbl[map_num][ev_num].or_mask[DOWN]  = or_mask[DOWN];
    }

    return 0;
}

/* ======================================================================== */
/*  EVENT_COMBINE    -- Register a combo event                              */
/* ======================================================================== */
int event_combine
(
    event_t     *event,
    const char  *name1,
    const char  *name2,
    int         combo_num
)
{
    UNUSED(event);
    UNUSED(name1);
    UNUSED(name2);
    UNUSED(combo_num);
    return 0;
}
