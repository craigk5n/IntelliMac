/*
 * snd_bridge.c — Sound backend for jzintMacUI
 *
 * Replaces snd_sdl.c. Instead of feeding audio to SDL, this backend
 * delivers PCM samples to the Swift layer via a callback.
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

/* ======================================================================== */
/*  SND_TICK     -- Drains audio data from the PSGs.                        */
/* ======================================================================== */
uint_32 snd_tick(periph_p p, uint_32 len)
{
    snd_t *snd = (snd_t *)p;
    int i;

    /* Mix all registered sound sources into the mix buffer */
    if (snd->mixbuf.num_dirty > 0)
    {
        sint_16 *mix = snd->mixbuf.dirty[0];

        if (g_audio_callback && mix)
        {
            g_audio_callback(mix, snd->buf_size);
        }

        /* Move dirty buffers to clean */
        for (i = 0; i < snd->mixbuf.num_dirty; i++)
        {
            snd->mixbuf.clean[snd->mixbuf.num_clean++] = snd->mixbuf.dirty[i];
        }
        snd->mixbuf.num_dirty = 0;
    }

    return len;
}

/* ======================================================================== */
/*  SND_FILL     -- Audio callback (originally for SDL, now for our bridge) */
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

    if (!snd || !src) return -1;

    snd->src = (snd_buf_t **)realloc(snd->src,
                (snd->src_cnt + 1) * sizeof(snd_buf_t *));
    if (!snd->src) return -1;

    snd->src[snd->src_cnt++] = src;
    src->snd = snd;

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
    snd->mixbuf.buf = (sint_16 *)calloc(buf_size * buf_cnt, sizeof(sint_16));
    if (!snd->mixbuf.buf) return -1;

    snd->mixbuf.dirty = (sint_16 **)calloc(buf_cnt, sizeof(sint_16 *));
    snd->mixbuf.clean = (sint_16 **)calloc(buf_cnt, sizeof(sint_16 *));
    if (!snd->mixbuf.dirty || !snd->mixbuf.clean) return -1;

    snd->mixbuf.tot_buf     = buf_cnt;
    snd->mixbuf.num_dirty   = 0;
    snd->mixbuf.num_clean   = buf_cnt;

    for (i = 0; i < buf_cnt; i++)
    {
        snd->mixbuf.clean[i] = snd->mixbuf.buf + i * buf_size;
    }

    snd->mixbuf.snd = snd;

    fprintf(stderr, "snd_bridge: init OK (rate=%d, buf_size=%d)\n", rate, buf_size);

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
