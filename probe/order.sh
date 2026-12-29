# the two programs under their sanitizers, 25 times each: alone, then with three busy processes per processor
n=$(sysctl -n hw.ncpu); echo "processors $n"
F="-Werror -O2 -DEI_RT_CHECK_INVARIANTS"
# the channel test's middle part, that also says how long making the tasks took and what is left in the channel
cat > chan.ei <<'P'
import std.time
fn main() uses io, threads, clock {
    let n: Chan[i64] = Chan.new()
    let got = Mutex.new(0 as i64)
    let none = Mutex.new(0 as i64)
    let mut ts: List[Task[()]] = List.new()
    let a = time.mono_ms()
    for i in 0..200 {
        let n2 = n
        let g = got
        let z = none
        ts.push(spawn(|| -> () {
            match n2.recv_timeout(400) {
                Some(v) => g.update(|x: i64| -> i64 x + v)
                None => z.update(|x: i64| -> i64 x + 1)
            }
        }))
    }
    let b = time.mono_ms()
    for i in 0..120 { n.send(1) }
    for t in ts { t.join() }
    let mut left = 0
    while n.try_recv().is_some() { left += 1 }
    print("spawning {b - a} ms, got {got.get()} timed out {none.get()} left {left}")
}
P
EIDER_CFLAGS="$F -fsanitize=thread" scripts/ei build chan.ei -o chan || { grep -n "pub fn" std/time.ei | head -40; exit 1; }
EIDER_CFLAGS="$F -fsanitize=address" scripts/ei build tests/run/wait_holding_mutex.ei -o hold
round() {
  echo "== $1: chan (thread sanitizer)"; for i in $(seq 1 25); do ./chan 2>&1 | tail -1; done | sort | uniq -c | sort -rn
  echo "== $1: wait_holding_mutex (address sanitizer), the lines in order"; for i in $(seq 1 25); do ./hold 2>&1 | tr '\n' ' '; echo; done | sort | uniq -c
}
round idle
pids=; for i in $(seq 1 $((n*3))); do (while :; do :; done) & pids="$pids $!"; done
round busy; kill $pids 2>/dev/null
echo done
