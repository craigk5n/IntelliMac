/*
 * jzintv_all.h — Umbrella header for jzIntv compilation
 *
 * jzIntv's headers have implicit dependencies on include order.
 * This header includes everything in the correct order, matching
 * the order used in jzintv.c. Force-included via -include flag.
 */

#ifndef JZINTV_ALL_H
#define JZINTV_ALL_H

#include "config.h"

/* SDL shim for keysym constants */
#include "sdl.h"

/* Core infrastructure */
#include "plat/plat.h"
#include "file/file.h"
#include "periph/periph.h"
#include "cp1600/cp1600.h"
#include "mem/mem.h"
#include "icart/icart.h"
#include "bincfg/bincfg.h"
#include "bincfg/legacy.h"

/* I/O */
#include "pads/pads.h"
#include "pads/pads_cgc.h"
#include "pads/pads_intv2pc.h"
#include "joy/joy.h"

/* Audio & Graphics */
#include "snd/snd.h"
#include "gfx/gfx.h"
#include "ay8910/ay8910.h"

/* Misc subsystems */
#include "demo/demo.h"
#include "stic/stic.h"
#include "speed/speed.h"
#include "debug/debug_.h"
#include "event/event.h"
#include "event/event_tbl.h"
#include "ivoice/ivoice.h"
#include "jlp/jlp.h"
#include "cfg/mapping.h"
#include "cfg/cfg.h"

#endif /* JZINTV_ALL_H */
