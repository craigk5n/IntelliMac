/*
 * event_bridge.c — Event/input backend for jzintMacUI
 *
 * Replaces event_sdl.c. Instead of polling SDL events, this backend
 * accepts input injection from the Swift layer via emu_inject_input().
 */

#include "../jzintv/config.h"
#include "sdl.h"
#include "periph/periph.h"
#include "pads/pads.h"
#include "event/event.h"
#include "event/event_tbl.h"
#include "cp1600/cp1600.h"
#include "cp1600/emu_link.h"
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
static const char *idx_to_name[EVENT_LAST];

/* Input event queue — lock-free single-producer single-consumer ring */
#define INPUT_QUEUE_SIZE 256

typedef struct {
    int         event_num;
    int         pressed;    /* 1 = down, 0 = up */
} input_event_t;

static input_event_t g_input_queue[INPUT_QUEUE_SIZE];
static volatile int  g_input_head = 0;
static volatile int  g_input_tail = 0;

/* ======================================================================== */
/*  EVENT_NAME_TO_NUM -- Look up event number by name                       */
/* ======================================================================== */
static int event_name_to_num(const char *name)
{
    int i;
    extern const int event_name_count;

    for (i = 0; i < event_name_count; i++)
    {
        if (event_names[i].name &&
            strcmp(event_names[i].name, name) == 0)
        {
            return (int)event_names[i].event_num;
        }
    }

    return -1;
}

/* ======================================================================== */
/*  EMU_INJECT_INPUT -- Called from Swift to inject controller input         */
/* ======================================================================== */
void emu_inject_input(const char *event_name, int pressed)
{
    int ev_num = event_name_to_num(event_name);
    if (ev_num < 0) return;

    int next = (g_input_head + 1) % INPUT_QUEUE_SIZE;
    if (next == g_input_tail) return; /* Queue full, drop event */

    g_input_queue[g_input_head].event_num = ev_num;
    g_input_queue[g_input_head].pressed   = pressed;
    g_input_head = next;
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

    /* Build index-to-name table */
    {
        extern const int event_name_count;
        int j;
        for (j = 0; j < event_name_count; j++)
        {
            int num = (int)event_names[j].event_num;
            if (num >= 0 && num < EVENT_LAST)
                idx_to_name[num] = event_names[j].name;
        }
    }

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

    fprintf(stderr, "event_bridge: init OK (tick=%p)\n", (void*)event->periph.tick);
    return 0;
}

/* ======================================================================== */
/*  EVENT_TICK       -- Processes pending events from our input queue        */
/* ======================================================================== */
uint_32 event_tick(periph_p p, uint_32 len)
{
    event_t *event = (event_t *)p;
    int map = event->cur_kbd;

    /* Process all queued input events */
    while (g_input_tail != g_input_head)
    {
        input_event_t evt = g_input_queue[g_input_tail];
        g_input_tail = (g_input_tail + 1) % INPUT_QUEUE_SIZE;

        if (evt.event_num < 0 || evt.event_num >= (int)EVENT_LAST)
            continue;

        event_mask_t *mask = &event->mask_tbl[map][evt.event_num];

        if (mask->word)
        {
            int ud = evt.pressed ? DOWN : UP;
            *mask->word = (*mask->word & mask->and_mask[ud])
                                       | mask->or_mask[ud];
        }

        event_count++;
    }

    /* Handle keyboard map change */
    if (event->change_kbd != event->cur_kbd)
    {
        event->prv_kbd = event->cur_kbd;
        event->cur_kbd = event->change_kbd;
    }

    return len;
}

/* ======================================================================== */
/*  EVENT_MAP        -- Maps an event to a particular AND/OR mask set        */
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

    if (!event || !name) return -1;
    if (map_num < 0 || map_num > 3) return -1;

    ev_num = event_name_to_num(name);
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
    return 0; /* Combos not yet supported in bridge */
}
