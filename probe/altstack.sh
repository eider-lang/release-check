# how often a program ends in AddressSanitizer's sigaltstack CHECK: Eider's test program with two versions, and plain C
sw_vers; clang --version | head -1; sysctl -n hw.ncpu
w=$PWD/w; mkdir -p $w; clang -dynamiclib -O1 -o $w/log.dylib probe/alt_log.c || exit 1
for v in old new; do
  (cd $v && sh scripts/previous.sh fetch >/dev/null 2>&1; scripts/ei --version && EIDER_CFLAGS="-O2 -fsanitize=address" scripts/ei build tests/run/unwrap_message.ei -o $w/$v) || exit 1
done
for m in 0 1; do clang -O2 -fsanitize=address -DMODE=$m -o $w/plain$m probe/alt_plain.c || exit 1; done
cat > $w/one.sh <<'I'
p=$1; o=$(DYLD_INSERT_LIBRARIES=$LOGLIB "$W/$p" 2>&1); c=$?
[ $c = 0 ] && ! echo "$o" | grep -q "ALT\|Sanitizer" || { echo "BAD $p exit $c"; echo "$o" | grep "ALT\|Sanitizer" | head -4; }
I
export W=$w
for round in quiet busy; do
  [ $round = busy ] && P=12 || P=3
  for lib in "" $w/log.dylib; do export LOGLIB=$lib; for p in old new plain0 plain1; do
    s=$(date +%s); jot ${N:-1500} | xargs -P$P -I{} sh $w/one.sh $p > $w/out; echo "== $round $p log=${lib:+yes}: $(grep -c ^BAD $w/out) bad of ${N:-1500}, $(($(date +%s)-s)) s"; grep -v ^BAD $w/out | sort | uniq -c | sort -rn | head -5
  done; done
done
