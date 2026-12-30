# where AddressSanitizer's sigaltstack CHECK at a thread's end comes from: setjmp and longjmp, which save and set the signal stack's state on Darwin, or _setjmp and _longjmp, which don't
sw_vers; clang --version | head -1
w=$PWD/w; mkdir -p $w; clang -dynamiclib -O1 -o $w/log.dylib probe/alt_log.c || exit 1
U="-Dsetjmp=_setjmp -Dlongjmp=_longjmp"; F="-O2 -fsanitize=address"
b() { (cd $1 && EIDER_CACHE=off EIDER_CFLAGS="$F $4" scripts/ei build $3 -o $w/$2) || echo "BUILD FAILED $2"; }
for v in old new; do (cd $v && sh scripts/previous.sh fetch >/dev/null 2>&1; scripts/ei --version) & done; wait
T=tests/run/unwrap_message.ei C=compiler/tests/run/task_catch.ei
b old old $T; b new new $T -DEI_RT_CHECK_INVARIANTS; b new new_ $T "$U"; b new catch $C; b new catch_ $C "$U"
c() { o=$1; shift; clang $F "$@" -o $w/$o probe/alt_plain.c || echo "BUILD FAILED $o"; }
c p0 -DMODE=0; c p1 -DMODE=1; c j0 -DMODE=0 -DJUMPS=6; c j1 -DMODE=1 -DJUMPS=6; c j1_ -DMODE=1 -DJUMPS=6 $U
for p in old new new_ catch catch_ p0 p1 j0 j1 j1_; do
  n=0; for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do $w/$p >$w/o 2>&1 || n=$((n+1)); done
  echo "== $p: $n of 20 failed; $(grep -m1 Sanitizer $w/o)"
done
for p in new new_ j1; do echo "-- calls of $p"; ALT_ALL=1 DYLD_INSERT_LIBRARIES=$w/log.dylib $w/$p 2>&1 | grep "ALT\|Sanit" | tail -14; done
