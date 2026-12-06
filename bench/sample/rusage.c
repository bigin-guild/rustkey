// Samples one process's physical footprint, CPU time and wakeups with
// proc_pid_rusage (RUSAGE_INFO_V4): the footprint is the number
// `footprint <pid>` prints, the constitution's memory measure.
//   rusage --pid N --seconds S --interval I   (CSV on stdout; t_s is
//   seconds of mach uptime, the clock CACurrentMediaTime reads)
// Exits 2 when the pid doesn't exist, 3 when it exits mid-run (the CSV then
// ends with an "incomplete" line).
#include <errno.h>
#include <libproc.h>
#include <mach/mach_time.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <time.h>

// The mach clock CACurrentMediaTime reads, so t_s lines up with RKBench's
// typing start and end.
static double now_s(void) {
    struct timespec ts;
    clock_gettime(CLOCK_UPTIME_RAW, &ts);
    return (double)ts.tv_sec + (double)ts.tv_nsec / 1e9;
}

static int sample(int pid, struct rusage_info_v4 *info) {
    return proc_pid_rusage(pid, RUSAGE_INFO_V4, (rusage_info_t *)info);
}

int main(int argc, char **argv) {
    long pid = -1;
    double seconds = 60, interval = 1;
    for (int i = 1; i + 1 < argc; i += 2) {
        if (strcmp(argv[i], "--pid") == 0) pid = strtol(argv[i + 1], NULL, 10);
        else if (strcmp(argv[i], "--seconds") == 0) seconds = strtod(argv[i + 1], NULL);
        else if (strcmp(argv[i], "--interval") == 0) interval = strtod(argv[i + 1], NULL);
        else {
            fprintf(stderr, "rusage: unknown argument %s\n", argv[i]);
            return 1;
        }
    }
    if (pid <= 0 || seconds <= 0 || interval <= 0) {
        fprintf(stderr, "usage: rusage --pid N --seconds S --interval I\n");
        return 1;
    }

    mach_timebase_info_data_t timebase;
    mach_timebase_info(&timebase);

    struct rusage_info_v4 info;
    if (sample((int)pid, &info) != 0) {
        fprintf(stderr, "rusage: no process with pid %ld (%s)\n", pid, strerror(errno));
        return 2;
    }

    printf("t_s,phys_footprint_bytes,cpu_ms,pkg_idle_wkups,interrupt_wkups\n");
    double start = now_s();
    for (;;) {
        double now = now_s(), t = now - start;
        // ri_user_time and ri_system_time are in mach absolute time units.
        double cpu_ms = (double)(info.ri_user_time + info.ri_system_time) * timebase.numer / timebase.denom / 1e6;
        printf("%.3f,%llu,%.3f,%llu,%llu\n", now, (unsigned long long)info.ri_phys_footprint, cpu_ms,
               (unsigned long long)info.ri_pkg_idle_wkups, (unsigned long long)info.ri_interrupt_wkups);
        fflush(stdout);
        if (t >= seconds) break;
        struct timespec pause = {(time_t)interval, (long)((interval - (time_t)interval) * 1e9)};
        nanosleep(&pause, NULL);
        if (sample((int)pid, &info) != 0) {
            printf("incomplete,pid %ld exited,,,\n", pid);
            fprintf(stderr, "rusage: pid %ld exited during the run\n", pid);
            return 3;
        }
    }
    return 0;
}
