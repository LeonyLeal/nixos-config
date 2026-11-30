# Desktop resource protection implementation plan

> Execute inline, preserving the current checkout and its existing staged and unstaged work. The user authorized the previously proposed fixes on 2026-11-02; no commits or branch changes are needed.

**Goal:** Prevent wallpaper crash loops and unbounded Docker/build resource use without removing applications, changing displays or disabling audio processing.

**Evidence:** Journal shows wallpaper restart counter 22773 on November 1 and global OOMs at 01:03 and 01:49 on November 2, with ZRAM exhausted. GitLab containers have no resource limits. SMART now reports media/integrity errors despite a passing summary; avoid disk stress, automatic deletion and adding disk swap.

**Approach:** Keep hardware decoding and animated playback. On player failure use the existing static fallback with hardware decoding disabled. Bound systemd restarts and stop per-frame journal output. Put Docker containers in a dedicated systemd slice (aggregate 6G MemoryHigh, 8G MemoryMax, 2G MemorySwapMax, CPUQuota 400%). Limit Nix builds to one job, four suggested cores.

**Tradeoffs:** Container workloads exceeding the aggregate budget may slow down or suffer a cgroup-local OOM. Individual applications remain installed. Containers explicitly selecting another cgroup parent can override the daemon default. Disk health remains an independent investigation; no claim of full resolution before representative use.

## Tasks

- [x] Verify SMART in a local password terminal and retain the result outside git.
- [x] Run the existing test suite with the already installed Lua interpreter.
- [x] Add behavioral wallpaper regression tests: video failure uses static fallback once; fallback failure exits; successful playback does not fall back; missing/empty video uses static; session termination does not respawn playback.
- [x] Run the tests red, implement the wrapper and systemd restart protection, and rerun green.
- [x] Configure Docker's default parent slice and aggregate budget; configure Nix build concurrency. Evaluate the actual NixOS configuration and validate generated units/daemon JSON.
- [x] Run the complete tests and relevant formatting/lint checks. Obtain an independent review of the changed files.
- [x] Build with bounded parallelism if disk health permits; activate only a verified result. Record any activation or verification limitation explicitly.

## Review focus

Preserve shutdown semantics with a child player; never retry a failing static image indefinitely; ensure all default Docker containers share one budget rather than limiting only dockerd; preserve existing flake/local changes; distinguish config validation from runtime verification and SSD health.

## Execution record

- SMART -H -A completed: summary PASSED, media/integrity errors 5,259,119, unsafe shutdowns 2,983; detailed read requested.
- Baseline initially failed solely because Lua was absent from PATH; rerunning with the installed interpreter.
- Implementation stays in place because the requested current configuration contains substantial pre-existing user changes; the index will remain untouched.
- Baseline: 49 tests passed with Lua supplied. Wallpaper failure tests observed red before implementation, then 8/8 passed; full suite now 54/54.
- CLI correction verified against mpvpaper: libmpv options must be supplied through -o, and its final -o replaces earlier ones. Static fallback explicitly supplies no-audio, image-display-duration=inf and hwdec=no.
- Nix configuration evaluation: no failed assertions. Docker daemon JSON: configuration OK. Slice unit accepted by systemd-analyze verify. Changed Nix files pass formatting, statix and deadnix; shell passes bash -n; git diff --check passes.
- Independent review: no critical/important findings; runtime slice membership and actual graphical playback still need activation checks. Reviewer requested this execution record be brought up to date.
- Detailed SMART read: XPG GAMMIX S41, firmware VB421D65; same error counters, No Errors Logged in the error information page. This inconsistency does not establish health or failure timing. No self-test or destructive test was run. Results retained in /tmp/nixos-performance-check/smart-full.txt.
- Offline dry-run overestimates source builds when caches are disabled. Cache-enabled dry-run needs nine paths (966.1 KiB download, 12.1 MiB unpacked); bounded rebuild started.
- Build succeeded with max-jobs=1, cores=4. System: /nix/store/rs990c5axkm0k5d4gzr1b8x1bn6csyr5-nixos-system-nixos-26.05.20261021.da6dc0e. Closure comparison showed no application/kernel/driver version changes; the pre-existing VS Code argv configuration was included.
- Local sudo terminal completed dry activation and switch successfully (exit 0) at approximately 09:30 -03. No running containers were interrupted. Wallpaper restarted explicitly after user-unit reload; slice started.
- Runtime verification: a temporary read-only/no-network PostgreSQL image process ran under /docker.slice/docker-workloads.slice and read memory.high=6442450944, memory.max=8589934592, memory.swap.max=2147483648, cpu.max=400000 100000. The test container removed itself. Nix runtime configuration reports cores=4/max-jobs=1.
- Wallpaper running with NRestarts=0, StartLimitBurst=3, interval 5 minutes, retry 15 seconds. An mpvpaper/libmpv assertion occurred while stopping the player during activation; the underlying native shutdown/decoder bug is not claimed fixed. Crash-loop containment and fallback are the implemented protection.
- Final full suite 54/54 passed; formatting, scoped lint, shell syntax and diff whitespace checks passed. No source commits, index changes, cache deletion, disk swap or disk stress tests performed. Normal NixOS activation performed its usual GRUB generation maintenance.
