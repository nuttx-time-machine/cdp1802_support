# 0027 — Legacy track: NuttX 7.18 with minnsh in a flat 32 KiB ROM

Status: Accepted (requested by Alan, amendment A6)
Date: 2026-10-01
Step: legacy track (after step-10)

## Context

Alan needs NSH on a CDP1802 with a 32 KiB ROM and no bank switching. The
smallest NSH of today's NuttX is 65.9 KB flat (ADR 0024, 0025), and the
recovery options of `docs/cdp1802/size-history.md` reach about 44 KB at
best. That document also measured NuttX 7.18's `stm32f103-minimum/minnsh`
at 12.8 KB of ARM code; at the CDP1802's 2.1 times ARM, about 27 KB.

## Options considered

1. Shrink today's NuttX (Tier 1–3 of size-history.md): about 44–49 KB,
   with large common-code changes. Does not reach 32 KiB.
2. NuttX 7.18 (2016-10) with `minnsh`: the release that size-history.md
   built and measured, so its size is known rather than estimated.
3. Another 2016–2018 release: not measured; the file-less NSH console was
   removed upstream in 2019 (size-history.md).

## Decision

Option 2. The port's `arch/cosmac` is backported to the 7.18 interface:

- Assembly (reset, NCRT, interrupt entry/exit, IE state, context switch)
  unchanged; the startup calls `os_start()`; the signal-return routine is
  left out (signals are not supported on this track yet).
- The 7.18 scheduler hooks (`up_block_task`, `up_unblock_task`,
  `up_release_pending`, `up_reprioritize_rtr`) update the lists as 7.18's
  armv6-m port does and switch through one helper,
  `cosmac_switch_to_head()`. In an interrupt handler they only change the
  lists: `cosmac_doirq()` resumes the frame of the new head, as before.
- `up_stack_frame()` runs after `up_initial_state()` in 7.18 and takes the
  top of the stack, where the initial register frame lies, so it rebuilds
  that frame below the reserved area.
- Console: `up_putc()` and a polled `up_getc()` on the sim1802 console.
  NSH without file descriptors reads with `std_readline()` (`up_getc()`)
  and prints through syslog.
- 7.18 gives a configuration without `/dev/console` the `SYSLOG_NONE`
  channel, which discards output; 7.18's own `minnsh` configurations print
  nothing because of it (`g_default_channel` of the ARM build points to
  `syslog_default_putc`). The board selects the hidden
  `SYSLOG_SERIAL_CONSOLE` when there is no `DEV_CONSOLE`, so the default
  channel is `up_putc()`. No common code is changed.
- `--gc-sections` and the link map are always on (7.18 has no Kconfig
  options for them).

## Consequences

- `sim1802/minnsh` is 26 774 bytes of ROM (5 994 free) and runs:
  help, echo, free, mb/mh/mw, xd, exec, exit.
- The 2016 command set only: no `ps`, `sleep`, `uptime`, files or
  scripts. No signals or pthreads.
- 2016 code: none of the fixes since 7.18, and nothing on this track can
  go upstream. The arch code is a fork of `cdp1802-port` and must be kept
  in step by hand.

## How to revisit

- Signals and pthreads on this track: port `cosmac_schedulesigaction.c`
  and `cosmac_sigdeliver.c` to the 7.18 interface, and measure the cost
  against the 5 994 free bytes.
- If today's NuttX gets a file-less console again (Tier 2 of
  size-history.md) and the compiler improves, compare again.
