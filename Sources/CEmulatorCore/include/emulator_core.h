/*
 * emulator_core.h — Public API for the jzIntv emulator core
 *
 * This is the interface between the Swift EmulatorBridge and the C
 * emulation core. All interaction with jzIntv goes through these functions.
 */

#ifndef EMULATOR_CORE_H
#define EMULATOR_CORE_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* ======================================================================== */
/*  Framebuffer dimensions                                                  */
/* ======================================================================== */
#define EMU_FRAME_WIDTH   160
#define EMU_FRAME_HEIGHT  200

/* ======================================================================== */
/*  Emulator lifecycle                                                      */
/* ======================================================================== */

/*  Initialize the emulator core. Call once before anything else.           */
/*  Returns 0 on success, non-zero on failure.                             */
int emu_init(void);

/*  Load a ROM and start emulation.                                        */
/*  rom_path: path to .rom, .bin, .int, or .itv file                       */
/*  bios_path: directory containing exec.bin and grom.bin                   */
/*  Returns 0 on success, non-zero on failure.                             */
int emu_load_rom(const char *rom_path, const char *bios_path);

/*  Run the emulator main loop (blocking — call from a background thread). */
/*  Returns when emu_request_stop() is called.                             */
int emu_run(int argc, char *argv[]);

/*  Request the emulator to stop (thread-safe).                            */
void emu_request_stop(void);

/*  Request pause toggle (thread-safe).                                    */
void emu_request_pause(void);

/*  Request reset (thread-safe).                                           */
void emu_request_reset(void);

/*  Clean up all resources. Call after emu_run() returns.                   */
void emu_shutdown(void);

/* ======================================================================== */
/*  Input injection                                                         */
/*  event_name: jzIntv event name (e.g., "PD0L_KP1", "PD0L_J_N")          */
/*  pressed: 1 for key down, 0 for key up                                  */
/* ======================================================================== */
void emu_inject_input(const char *event_name, int pressed);

/* ======================================================================== */
/*  Framebuffer access                                                      */
/*  The framebuffer callback is called from the emulation thread each       */
/*  time a new frame is rendered. The buffer contains 160x200 pixels in     */
/*  RGBA8888 format (4 bytes per pixel).                                   */
/* ======================================================================== */
typedef void (*emu_frame_callback_t)(const uint8_t *rgba_buf,
                                      int width, int height);

void emu_set_frame_callback(emu_frame_callback_t callback);

/* ======================================================================== */
/*  Audio access                                                            */
/*  The audio callback is called from the emulation thread when audio       */
/*  samples are available. Samples are signed 16-bit PCM, mono.            */
/* ======================================================================== */
typedef void (*emu_audio_callback_t)(const int16_t *samples, int count);

void emu_set_audio_callback(emu_audio_callback_t callback);

#ifdef __cplusplus
}
#endif

#endif /* EMULATOR_CORE_H */
