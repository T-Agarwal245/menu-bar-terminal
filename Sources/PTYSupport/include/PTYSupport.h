#include <sys/types.h>
pid_t terminal_spawn(int *master, const char *executable, char *const argv[], char *const env[], const char *directory, unsigned short cols, unsigned short rows);

int terminal_available(int master);
