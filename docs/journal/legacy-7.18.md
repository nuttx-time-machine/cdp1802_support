# Legacy track — NuttX 7.18 minnsh in a flat 32 KiB ROM

Date: 2026-10-01. Amendment A6, ADR 0027.
Branches: nuttx `cdp1802-7.18` at `8416105af5` (on tag `nuttx-7.18`),
apps `cdp1802-7.18` at `e5cc2bb63` (the tag, unchanged).

## Request

Alan: "Please port an old NuttX version (from 2016) that has the minnsh
support. I need CDP1802 port working on 32KB ROM without bank switch."

## Reference: the 2016 minnsh on ARM

`stm32f103-minimum/minnsh` of 7.18 with the host's arm-none-eabi-gcc
(`-nostartfiles`/`-nodefaultlibs` removed, as in size-history.md):

```
   text	   data	    bss	    dec	    hex	filename
  12808	      8	    808	  13624	   3538	nuttx
```

The console needs only `up_putc()` and `up_getc()`: NSH reads with
`std_readline()` and prints through `vsyslog()`.

## What was done

- `arch/cosmac` backported to the 7.18 interface (commit `439bf17b74`):
  see ADR 0027 for the scheduler hooks, `up_stack_frame()` and the rest.
- Board `configs/sim1802` and `sim1802/minnsh` (commit `8416105af5`).

## What failed on the way

1. **Wrong apps directory.** `configure.sh -a ../../apps` is relative to
   the nuttx directory, so the first configure pointed at the 2026 `apps/`
   and its `make` stopped in `apps/platform` (error 127). No file in
   `apps/` changed (checked with `find -newer`). Fixed with `-a ../apps`.
2. **Link error**: `cosmac_sigreturn` (`cosmac_doswitch.S`) uses
   `XCPTCONTEXT_SIGSIZE`, which the 7.18 `irq.h` does not define (no
   signals). The routine was removed from the 7.18 copy.
3. **No output from NSH.** The first run echoed the typed commands but
   printed no prompt and no answers:

   ```
   [Khelp
   [Knosuchcmd
   [Kexit
   @ Cycle limit 60000000 reached
   ```

   `CONFIG_SYSLOG_NONE=y`: without `/dev/console`, 7.18's default syslog
   channel is `syslog_default_putc`, which discards. The ARM build above
   has the same channel (`g_default_channel` = `f12b0008 f12b0008
   f32b0008`, i.e. `syslog_default_putc` at 0x08002bf0): 7.18's minnsh
   printed nothing either. Fixed in the board's Kconfig (ADR 0027).

## Result

```
   text	   data	    bss	    dec	    hex	filename
  26771	      3	    279	  27053	   69ad	nuttx.elf
```

ROM 26 774 of 32 768 bytes (5 994 free). CDP1802/ARM = 2.09.

```
NuttShell (NSH)
nsh> help
help usage:  help [-v] [<cmd>]

  ?	exec	free	mb	mw
  echo	exit	help	mh	xd
nsh> echo hello from the CDP1802
hello from the CDP1802
nsh> free
	total	used	free	largest
Mem:	31456	1704	29752	29752
nsh> mb 0xf000=0x5a
  f000 = 0x21 -> 0x5a
nsh> mh 0xf002=0x1234
  f002 = 0xa00f -> 0x1234
nsh> xd 0xf000 8
Hex dump:
0: 5a 24 12 34 46 b5 af 10                         Z$.4F...
nsh> nosuchcmd
nsh: nosuchcmd: command not found
```

- Timer: 119 entries into `sim1802_timerisr` in 3 000 000 machine cycles
  (`--trace`); 120 expected at 4 MHz and 50 ms ticks.
- Stress: 450 commands (`echo`, `mb`, `xd 0x0100 32`, 150 each): all
  150 echoes and dumps correct, heap unchanged (1 704 used), no ROM write.
- `check-sp-safety.py` with the standard exemptions: OK.
- nxstyle: clean on every new C file and header.

Where the bytes are (link map, text + rodata + data):

| Library | Bytes |
|---|---:|
| libsched (kernel) | 8 231 |
| libapps (NSH, readline) | 7 159 |
| libc | 5 092 |
| libmm | 2 619 |
| libarch (CDP1802) | 2 039 |
| libboard | 581 |
| libdrivers (syslog) | 481 |
| libgcc | 460 |

## Not verified

- Context switches from an interrupt handler: `minnsh` has no task that
  an interrupt wakes. Boot (idle to NSH) and `exit` (NSH back to idle)
  exercise the thread-level switch and `_exit()`.
- Real hardware.

## Test

`scripts/test-legacy-minnsh.sh` (15 s): builds from `distclean`, checks
the ROM size and R2 safety, runs the commands, counts timer interrupts.
