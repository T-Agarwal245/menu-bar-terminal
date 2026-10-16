// Read-only resource sampling for a PID owned by the current user.
#include <libproc.h>
#include <sys/resource.h>
#include <time.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

static double now(void) {
    struct timespec value;
    clock_gettime(CLOCK_MONOTONIC, &value);
    return value.tv_sec + value.tv_nsec / 1e9;
}

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "Usage: measure-idle PID [seconds=10] [samples=3]\n"); return 2; }
    int pid = atoi(argv[1]);
    int seconds = argc > 2 ? atoi(argv[2]) : 10;
    int samples = argc > 3 ? atoi(argv[3]) : 3;
    if (pid <= 0 || seconds <= 0 || samples <= 0) return 2;
    for (int i = 0; i < samples; ++i) {
        struct rusage_info_v4 before = {0}, after = {0};
        if (proc_pid_rusage(pid, RUSAGE_INFO_V4, (rusage_info_t *)&before)) { perror("proc_pid_rusage"); return 1; }
        double start = now();
        sleep(seconds);
        if (proc_pid_rusage(pid, RUSAGE_INFO_V4, (rusage_info_t *)&after)) { perror("proc_pid_rusage"); return 1; }
        double elapsed = now() - start;
        double cpu = (double)((after.ri_user_time - before.ri_user_time) +
                             (after.ri_system_time - before.ri_system_time)) / 1e9;
        printf("{\"pid\":%d,\"seconds\":%.3f,\"cpu_percent_one_core\":%.4f,"
               "\"resident_mib\":%.3f,\"interrupt_wakeups_per_second\":%.4f,"
               "\"package_idle_wakeups_per_second\":%.4f}\n",
               pid, elapsed, 100.0 * cpu / elapsed, after.ri_resident_size / 1048576.0,
               (after.ri_interrupt_wkups - before.ri_interrupt_wkups) / elapsed,
               (after.ri_pkg_idle_wkups - before.ri_pkg_idle_wkups) / elapsed);
        fflush(stdout);
    }
    return 0;
}
