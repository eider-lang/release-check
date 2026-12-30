// logs every sigaltstack call that fails, with errno and what the thread has
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <errno.h>
#include <unistd.h>
#include <pthread.h>
static int my(const stack_t *n, stack_t *o) {
  int r = sigaltstack(n, o), e = errno;
  if (r || getenv("ALT_ALL")) {
    stack_t c = {0}; int r2 = sigaltstack(NULL, &c); char b[256];
    int k = snprintf(b, sizeof b, "ALT r %d errno %d new sp %p size %zu flags %d; has (%d) sp %p size %zu flags %d main %d\n", r, e, n ? n->ss_sp : 0, n ? (size_t)n->ss_size : 0, n ? n->ss_flags : -1, r2, c.ss_sp, (size_t)c.ss_size, c.ss_flags, pthread_main_np());
    write(2, b, k); errno = e;
  }
  return r;
}
__attribute__((used, section("__DATA,__interpose"))) static struct { const void *a, *b; } ip = { (const void *)my, (const void *)sigaltstack };
