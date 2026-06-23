/*
 * crash_trace.c — Signal handler for debugging SIGSEGV during development
 *
 * Installs a signal handler that prints a message before the process dies,
 * allowing us to see the last stderr output from our fprintf traces.
 */

#include "../jzintv/config.h"
#include <signal.h>
#include <execinfo.h>

static void crash_handler(int sig)
{
    void *bt[64];
    int count;

    fprintf(stderr, "\n=== CRASH: Signal %d (SIGSEGV) ===\n", sig);
    fflush(stderr);

    count = backtrace(bt, 64);
    backtrace_symbols_fd(bt, count, 2); /* fd 2 = stderr */

    fprintf(stderr, "=== END BACKTRACE ===\n");
    fflush(stderr);

    /* Re-raise to get the default behavior (core dump) */
    signal(sig, SIG_DFL);
    raise(sig);
}

/* Called from emu_core.c before starting the emulator */
void crash_trace_install(void)
{
    signal(SIGSEGV, crash_handler);
    signal(SIGBUS,  crash_handler);
    signal(SIGABRT, crash_handler);
    fprintf(stderr, "crash_trace: signal handlers installed\n");
}
