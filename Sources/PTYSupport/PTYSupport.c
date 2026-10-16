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
