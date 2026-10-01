#!/usr/bin/env bash
# scripts/test-legacy-minnsh.sh -- legacy track (amendment A6): NuttX 7.18
#   sim1802:minnsh, the 2016 minimal NSH, in a flat 32 KiB ROM (HW32/32,
#   no banking).
#   PASS needs: the build fits the ROM (hw32.ld asserts it), the
#   interrupt-safety check of R2 passes, NSH boots from the ROM image and
#   answers help, echo, free, mb and xd, reports an unknown command, makes
#   no ROM write (--rom-writes trap), and the system timer interrupts
#   about once per tick.
#   NuttX 7.18 builds in the source tree (legacy/nuttx), not in build/.
#   Without a poweroff command the run ends at the cycle limit.
set -uo pipefail
cd "$(dirname "$0")/.."
. scripts/env.sh
fail() { echo "FAIL: $*"; exit 1; }

scripts/legacy-setup.sh > /dev/null || fail "legacy-setup"
n=legacy/nuttx
log=build/legacy-minnsh.log
mkdir -p build

( cd $n && make distclean > /dev/null 2>&1
  cd tools && ./configure.sh -a ../apps sim1802/minnsh > /dev/null && cd .. &&
  make olddefconfig > /dev/null 2>&1 && make -j1 ) > $log 2>&1 \
  || { tail -20 $log; fail "build (log: $log)"; }
elf=$n/nuttx.elf

read -r text data <<< "$(cdp1802-elf-size $elf | awk 'NR == 2 { print $1, $2 }')"
rom=$((text + data))
[ $rom -le 32768 ] || fail "ROM image $rom bytes > 32768"
echo "ok: sim1802:minnsh builds: ROM $rom of 32768 bytes ($((32768 - rom)) free)"

python3 scripts/check-sp-safety.py --allow __start --allow cosmac_irq_entry \
  --allow cosmac_fullcontextrestore $elf > build/legacy-minnsh-sp.txt 2>&1
grep -q "sp-safety: OK" build/legacy-minnsh-sp.txt \
  || { cat build/legacy-minnsh-sp.txt; fail "sp-safety"; }
echo "ok: sp-safety"

out=$(printf '%s\n' "help" "echo hello 1802" "free" "mb 0xf000=0x5a" \
        "xd 0xf000 4" "nosuchcmd" "exit" \
      | RUN_TIMEOUT=300 scripts/run.sh --rom-writes trap --max-cycles 40000000 \
        $elf 2>&1 | tr -d '\r' | sed 's/\x1b\[K//g')
grep -qi "rom write" <<< "$out" && { echo "$out"; fail "ROM write"; }
for want in "NuttShell (NSH)" "help usage:" "hello 1802" "Mem:" \
            "f000 = 0x.. -> 0x5a" "0: 5a" "nosuchcmd: command not found"; do
  grep -q -- "$want" <<< "$out" || { echo "$out"; fail "missing: $want"; }
done
echo "ok: NSH answers help, echo, free, mb, xd and an unknown command"

# 4 MHz / 8 = 500 000 machine cycles per second, 50 ms ticks: one timer
# interrupt every 25 000 cycles, 120 in 3 000 000.
isr=$(printf '%04x' "0x$(cdp1802-elf-nm $elf | awk '$3 == "sim1802_timerisr" { print $1 }')")
ticks=$(printf '' | RUN_TIMEOUT=300 scripts/run.sh --trace --rom-writes trap \
          --max-cycles 3000000 $elf 2>&1 | grep -ci "($isr)")
[ "$ticks" -ge 110 ] && [ "$ticks" -le 125 ] \
  || fail "timer interrupts in 3 000 000 cycles: $ticks (expected about 120)"
echo "ok: $ticks timer interrupts in 3 000 000 cycles"

echo "PASS: legacy sim1802:minnsh"
