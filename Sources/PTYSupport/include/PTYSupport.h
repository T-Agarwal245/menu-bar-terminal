#include <sys/types.h>
pid_t terminal_spawn(int *master, const char *executable, char *const argv[], char *const env[], const char *directory, unsigned short cols, unsigned short rows);

int terminal_available(int master);

#include <stdint.h>
uint64_t terminal_process_identity(pid_t pid);
int terminal_same_session(pid_t process, pid_t shell);
int terminal_process_alive(pid_t pid, uint64_t identity);
void terminal_shutdown(pid_t shell, pid_t foreground, uint64_t identity);

void terminal_hangup_paused_job(pid_t job, uint64_t identity, pid_t shell);

int terminal_process_stopped(pid_t job);
