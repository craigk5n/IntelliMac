/*
 * snd_bridge.c — Sound backend for IntelliMac
 *
 * Replaces snd_sdl.c. Mixes PSG output buffers and delivers PCM
 * samples to the Swift layer via a callback instead of SDL audio.
 */

#include "../jzintv/config.h"
#include "periph/periph.h"
#include "snd/snd.h"
#include "emulator_core.h"
#include <string.h>
#include <stdlib.h>

/* Audio callback set by Swift */
static emu_audio_callback_t g_audio_callback = NULL;

void emu_set_audio_callback(emu_audio_callback_t callback)
{
    g_audio_callback = callback;
}

/* Stub SDL lock/unlock (no threading concerns — we run single-threaded) */
static void SDL_LockAudio(void) {}
static void SDL_UnlockAudio(void) {}

/* ======================================================================== */
/*  SND_TICK     -- Mix source buffers and deliver audio to Swift.           */
/*                                                                          */
/*  This is a simplified port of the original snd.c snd_tick(). It:         */
/*  1. Collects dirty buffers from all sources (PSGs)                       */
/*  2. Mixes them into the mixbuf                                           */
/*  3. Delivers mixed audio via the callback                                */
/*  4. Returns clean buffers to sources                                     */
/* ======================================================================== */
uint_32 snd_tick(periph_p p, uint_32 len)
{
    snd_t   *snd = (snd_t *)p;
    int     i, j, k;
    int     min_num_dirty, drop = 0, will_drop = 0;
    sint_16 *clean;
    int     mixbuf[4096]; /* Temp 32-bit mix buffer */
    int     mix;
    uint_64 new_now;

    if (snd->src_cnt == 0)
        return len;

    if (snd->mixbuf.num_clean == 0)
        return 0;

    /* Collect drop requests from sources */
    for (i = 0; i < snd->src_cnt; i++)
    {
        if (snd->src[i]->drop > will_drop)
            will_drop = snd->src[i]->drop;
    }
    for (i = 0; i < snd->src_cnt; i++)
    {
        snd->src[i]->tot_drop += will_drop;
        snd->src[i]->drop = 0;
    }
    drop += will_drop;

    /* Find minimum dirty buffer count across all sources */
    min_num_dirty = snd->mixbuf.num_clean + drop;
    for (i = 0; i < snd->src_cnt; i++)
    {
        if (snd->src[i]->num_dirty < min_num_dirty)
            min_num_dirty = snd->src[i]->num_dirty;
    }

    snd->mixbuf.drop = drop - min_num_dirty;
    if (snd->mixbuf.drop < 0)
        snd->mixbuf.drop = 0;
    snd->mixbuf.tot_drop += drop - snd->mixbuf.drop;

    /* Mix dirty buffers from sources into mixbuf clean buffers */
    for (i = drop; i < min_num_dirty; i++)
    {
        clean = snd->mixbuf.clean[--snd->mixbuf.num_clean];

        if (snd->src_cnt == 1)
        {
            /* Single source: swap buffers instead of copying */
            sint_16 *tmp = snd->src[0]->dirty[i];
            snd->src[0]->dirty[i] = clean;
            clean = tmp;
        }
        else
        {
            /* Multiple sources: mix at 32-bit then saturate to 16-bit */
            memset(mixbuf, 0, snd->buf_size * sizeof(int));
            for (j = 0; j < snd->src_cnt; j++)
                for (k = 0; k < snd->buf_size; k++)
                    mixbuf[k] += snd->src[j]->dirty[i][k];

            for (j = 0; j < snd->buf_size; j++)
            {
                mix = mixbuf[j];
                if (mix >  0x7FFF) mix =  0x7FFF;
                if (mix < -0x8000) mix = -0x8000;
                clean[j] = mix;
            }
        }

        /* Apply volume attenuation */
        if (snd->atten > 0)
        {
            int shift = snd->atten >> 1;
            for (j = 0; j < snd->buf_size; j++)
                clean[j] >>= shift;
        }

        /* Deliver to Swift via callback */
        if (g_audio_callback)
            g_audio_callback(clean, snd->buf_size);

        /* Place mixed buffer on dirty list */
        if (snd->mixbuf.num_dirty == 0)
            snd->mixbuf.top_dirty_ptr = 0;
        snd->mixbuf.dirty[snd->mixbuf.num_dirty++] = clean;
    }

    /* Return processed buffers to sources' clean lists */
    for (i = 0; i < snd->src_cnt; i++)
    {
        for (j = 0; j < min_num_dirty; j++)
            snd->src[i]->clean[snd->src[i]->num_clean++] =
                snd->src[i]->dirty[j];

        snd->src[i]->num_dirty -= min_num_dirty;
        for (j = 0; j < snd->src[i]->num_dirty; j++)
            snd->src[i]->dirty[j] = snd->src[i]->dirty[min_num_dirty + j];
    }

    /* Reclaim mixbuf dirty buffers as clean (we've already delivered them) */
    for (i = 0; i < snd->mixbuf.num_dirty; i++)
        snd->mixbuf.clean[snd->mixbuf.num_clean++] = snd->mixbuf.dirty[i];
    snd->mixbuf.num_dirty = 0;

    /* Calculate how many system ticks this accounted for */
    snd->samples  += min_num_dirty * snd->buf_size;
    snd->tot_frame += min_num_dirty;
    new_now = (double)snd->samples * 894886.0 / snd->rate;

    if (new_now > snd->periph.now)
        len = new_now - snd->periph.now;

    return len;
}

/* ======================================================================== */
/*  SND_FILL     -- Originally SDL audio callback; unused in bridge mode    */
/* ======================================================================== */
void snd_fill(void *udata, uint_8 *stream, int len)
{
    UNUSED(udata);
    UNUSED(stream);
    UNUSED(len);
}

/* ======================================================================== */
/*  SND_REGISTER -- Registers a sound input buffer with the sound object    */
/* ======================================================================== */
int snd_register(periph_p p, snd_buf_t *src)
{
    snd_t *snd = (snd_t *)p;
    int i;

    if (!snd || !src) return -1;

    /* Clear and set parent */
    memset(src, 0, sizeof(snd_buf_t));
    src->snd = snd;

    /* Allocate clean/dirty buffer arrays and PCM data */
    src->num_clean = snd->buf_cnt;
    src->tot_buf   = snd->buf_cnt;
    src->num_dirty = 0;

    src->buf   = CALLOC(sint_16,   snd->buf_size * src->num_clean);
    src->clean = CALLOC(sint_16 *, src->num_clean);
    src->dirty = CALLOC(sint_16 *, src->num_clean);

    if (!src->buf || !src->clean || !src->dirty)
    {
        fprintf(stderr, "snd_register: Out of memory allocating sndbuf.\n");
        return -1;
    }

    for (i = 0; i < src->num_clean; i++)
    {
        src->clean[i] = src->buf + i * snd->buf_size;
        src->dirty[i] = NULL;
    }

    /* Add to source list */
    snd->src_cnt++;
    snd->src = (snd_buf_t **)realloc(snd->src,
                snd->src_cnt * sizeof(snd_buf_t *));
    if (!snd->src) return -1;

    snd->src[snd->src_cnt - 1] = src;

    return 0;
}

/* ======================================================================== */
/*  SND_INIT     -- Initialize the sound subsystem                          */
/* ======================================================================== */
int snd_init(snd_t *snd, int rate, char *raw_file,
             int user_snd_buf_size, int user_snd_buf_cnt)
{
    int buf_size, buf_cnt, i;

    UNUSED(raw_file);

    memset(snd, 0, sizeof(snd_t));

    buf_size = user_snd_buf_size > 0 ? user_snd_buf_size : SND_BUF_SIZE_DEFAULT;
    buf_cnt  = user_snd_buf_cnt  > 0 ? user_snd_buf_cnt  : SND_BUF_CNT_DEFAULT;

    snd->buf_size = buf_size;
    snd->buf_cnt  = buf_cnt;
    snd->rate     = rate;

    /* Allocate mix buffer */
    snd->mixbuf.num_clean = buf_cnt;
    snd->mixbuf.tot_buf   = buf_cnt;
    snd->mixbuf.num_dirty = 0;

    snd->mixbuf.buf   = (sint_16 *)calloc(buf_size * buf_cnt, sizeof(sint_16));
    snd->mixbuf.clean = (sint_16 **)calloc(buf_cnt, sizeof(sint_16 *));
    snd->mixbuf.dirty = (sint_16 **)calloc(buf_cnt, sizeof(sint_16 *));

    if (!snd->mixbuf.buf || !snd->mixbuf.clean || !snd->mixbuf.dirty)
        return -1;

    for (i = 0; i < buf_cnt; i++)
        snd->mixbuf.clean[i] = snd->mixbuf.buf + i * buf_size;

    snd->mixbuf.snd = snd;

    /* Set up as a peripheral */
    snd->periph.read      = NULL;
    snd->periph.write     = NULL;
    snd->periph.peek      = NULL;
    snd->periph.poke      = NULL;
    snd->periph.tick       = snd_tick;
    snd->periph.min_tick   = 0;
    snd->periph.max_tick   = ~0U;
    snd->periph.addr_base  = 0;
    snd->periph.addr_mask  = 0;

    return 0;
}
