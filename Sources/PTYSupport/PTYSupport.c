#include "PTYSupport.h"
#include <util.h>
#include <unistd.h>
#include <fcntl.h>
#include <signal.h>

pid_t terminal_spawn(int *master, const char *executable, char *const argv[], char *const env[], const char *directory, unsigned short cols, unsigned short rows) {
    struct winsize size = { .ws_row = rows, .ws_col = cols };
    pid_t pid = forkpty(master, NULL, NULL, &size);
    if (pid == 0) {
        // No Swift/Foundation work is safe between fork and exec in a GUI process.
        sigset_t mask;
        sigemptyset(&mask);
        sigprocmask(SIG_SETMASK, &mask, NULL);
        signal(SIGPIPE, SIG_DFL);
        signal(SIGINT, SIG_DFL);
        signal(SIGQUIT, SIG_DFL);
        signal(SIGTERM, SIG_DFL);
        signal(SIGHUP, SIG_DFL);
        if (chdir(directory) != 0) _exit(126);
        execve(executable, argv, env);
        _exit(127);
    }
    if (pid > 0) {
        fcntl(*master, F_SETFD, FD_CLOEXEC);
        fcntl(*master, F_SETFL, fcntl(*master, F_GETFL) | O_NONBLOCK);
    }
    return pid;
}

#include <sys/ioctl.h>
int terminal_available(int master) {
    int count = 0;
    ioctl(master, FIONREAD, &count);
    return count;
}

#include <libproc.h>
#include <sys/proc.h>
#include <sys/wait.h>
#include <errno.h>

uint64_t terminal_process_identity(pid_t pid) {
    struct proc_bsdinfo info;
    if (proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, sizeof(info)) != sizeof(info)) return 0;
    return info.pbi_start_tvsec * 1000000ULL + info.pbi_start_tvusec;
}
int terminal_same_session(pid_t process, pid_t shell) {
    return process > 0 && shell > 0 && getsid(process) == shell;
}
int terminal_process_alive(pid_t pid, uint64_t identity) {
    struct proc_bsdinfo info;
    if (!identity) return -1;
    if (proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, sizeof(info)) != sizeof(info))
        return errno == ESRCH ? 0 : -1;
    return info.pbi_status != SZOMB && terminal_process_identity(pid) == identity;
}
void terminal_shutdown(pid_t shell, pid_t foreground, uint64_t identity) {
    int verified = identity && terminal_process_identity(shell) == identity;
    // HUP preserves signal dispositions (e.g. nohup). Only the shell knows which
    // background jobs were disowned; let its normal HUP handling notify them.
    if (verified && foreground > 0 && foreground != shell && terminal_same_session(foreground, shell))
        kill(-foreground, SIGHUP);
    if (verified) kill(shell, SIGHUP);
    int status;
    for (int attempt = 0; attempt < 30; attempt++) {
        pid_t result = waitpid(shell, &status, WNOHANG);
        if (result == shell || (result < 0 && errno == ECHILD)) return;
        usleep(10000);
    }
    // Never escalate to killing historical descendants or hangup-protected jobs.
    if (terminal_process_identity(shell) == identity) kill(shell, SIGKILL);
    while (waitpid(shell, &status, 0) < 0 && errno == EINTR) {}
}

int terminal_process_stopped(pid_t job) {
    struct proc_bsdinfo info;
    return proc_pidinfo(job, PROC_PIDTBSDINFO, 0, &info, sizeof(info)) == sizeof(info) && info.pbi_status == SSTOP;
}
void terminal_hangup_paused_job(pid_t job, uint64_t identity, pid_t shell) {
    if (!identity || terminal_process_identity(job) != identity || !terminal_same_session(job, shell)) return;
    kill(job, SIGHUP);
    kill(job, SIGCONT);
    // A child paused before exec may still have the shell's temporary signal
    // dispositions. Revalidate and redeliver HUP after it can resume startup.
    // Ignored/trapped HUP remains respected; no descendant receives SIGKILL.
    usleep(10000);
    if (terminal_process_identity(job) == identity && terminal_same_session(job, shell)) kill(job, SIGHUP);
}
