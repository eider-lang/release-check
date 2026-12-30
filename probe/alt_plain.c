// threads that start and end, and nothing of Eider: MODE 0 as they are; 1 with a signal stack of their own, put back at the end
#include <pthread.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <setjmp.h>
#ifndef MODE
#define MODE 0
#endif
static void *run(void *p) {
#if MODE
  stack_t s = {0}, o = {0}; s.ss_sp = p; s.ss_size = 65536; sigaltstack(&s, &o);
#endif
#ifdef JUMPS
  static __thread jmp_buf jb; for (volatile int i = 0; i < JUMPS; i++) if (setjmp(jb) == 0) { puts("in"); longjmp(jb, 1); }
#endif
  char *volatile m = malloc(100); m[1] = 1; free(m);
#if MODE
  if (o.ss_flags & SS_DISABLE) { o.ss_sp = 0; o.ss_size = 65536; o.ss_flags = SS_DISABLE; }
  sigaltstack(&o, 0);
#endif
  return 0;
}
int main(void) {
  void *a = mmap(0, 65536, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0); pthread_t t;
  if (pthread_create(&t, 0, run, a)) return 3;
  pthread_join(t, 0); munmap(a, 65536); puts("end"); return 0;
}
