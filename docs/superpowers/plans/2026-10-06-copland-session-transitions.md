# Copland Session Transitions Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Start the Copland login transition as soon as the Hyprland session starts and preserve a complete, reliable logout transition.

**Architecture:** Launch the existing Quickshell overlay without waiting for `hyprctl monitors`; keep its reactive `Quickshell.screens` model alive until the first monitor window exists and create additional windows as screens become available. Remove the QML login hold, use a 2.4-second session transition (the 16-second minimum belongs only to boot loading), use elapsed wall time, give logout a distinct Quickshell config path, log window start/end, and ensure session termination still occurs if animation startup fails or no monitor window appears.

**Tech Stack:** NixOS Home Manager modules, Hyprland Lua events, Bash, Quickshell/QML, Python unittest.

**Spec:** `docs/superpowers/specs/2026-10-06-copland-boot-session-transitions-design.md`

## Global Constraints

- Start login/logout animations without an artificial wait and keep them around 2.4 seconds.
- Keep the current greeter, Quickshell package, per-monitor windows, and Copland assets.
- Preserve logout ordering: show the transition, wait for it, then terminate the session.
- Keep Quickshell window/error output in its per-instance log and boot/shutdown status in the persistent system journal.
- Do not add packages or change installed packages, application themes, Dock, or workspace behavior.
- Do not create implementation commits until the user tests the transitions and approves them; commit only after that approval.

## Review Focus

- Hyprland can start before `hyprctl monitors` returns outputs; pin with `test_launches_without_waiting_for_a_monitor`.
- A repeated `hyprland.start` event must not launch two overlays; pin with `test_launches_only_once_per_session`.
- Login branding must begin at elapsed time zero; pin with `test_login_logo_has_no_initial_hold`.
- A failed or stalled Quickshell animation must not strand logout; pin with `test_terminates_session_when_animation_fails` and `test_a_quickshell_that_never_opens_a_window_cannot_block_logout`.
- Missing `XDG_SESSION_ID` must still end the caller’s session using the existing fallback; pin with `test_terminates_callers_session_when_session_id_is_not_exported`.

---

### Task 1: Launch the login overlay without polling for monitors

**Files:**
- Modify: `home/themes/copland/login.sh`
- Modify: `home/themes/copland/dms.nix`
- Modify: `tests/test_copland_login.py`

**Interfaces:**
- Consumes: `hyprland.start` and the existing Quickshell shell path.
- Produces: `login.sh <quickshell> <transition-shell>`, which uses the existing per-session marker and launches Quickshell once without querying monitor state.

- [x] **Step 1: Replace the monitor-wait test** with `test_launches_without_waiting_for_a_monitor`. Use a fake Quickshell executable that records invocation and a failing fake `hyprctl`; assert Quickshell starts once without invoking `hyprctl` or `sleep`.
- [x] **Step 2: Run the focused test and verify it fails** because the current script polls `hyprctl monitors`.

  Run: `python3 -B -m unittest discover -s tests -p 'test_copland_login.py' -v`

  Expected: the new immediate-launch test fails against the current script.
- [x] **Step 3: Simplify `login.sh` to accept only Quickshell and shell paths.** Keep the runtime marker based on `HYPRLAND_INSTANCE_SIGNATURE`, set `COPLAND_TRANSITION_MODE=login`, and execute Quickshell. Update `dms.nix` to stop passing Hyprland, grep, and sleep executables.
- [x] **Step 4: Add and run `test_launches_only_once_per_session`.** Invoke the script twice with the same instance signature and assert there is only one Quickshell launch.

  Run: `python3 -B -m unittest discover -s tests -p 'test_copland_login.py' -v`

  Expected: both immediate launch and duplicate suppression pass.
- [x] **Step 5: Record Task 1 complete in the ledger.** Defer its commit until the user tests the transitions and approves them.

### Task 2: Remove the login animation hold and verify monitor coverage

**Files:**
- Modify: `home/themes/copland/transition.qml`
- Modify: `tests/test_copland_login.py`

**Interfaces:**
- Consumes: the immediate Quickshell process from Task 1 and `Quickshell.screens`.
- Produces: a full-screen Copland background with the emblem beginning its animation at elapsed time zero on every available monitor.

- [x] **Step 1: Add `test_login_logo_has_no_initial_hold` and `test_late_monitor_gets_a_full_animation_before_shell_exit`.** Assert the login opacity begins from elapsed time zero and the QML still uses `Variants` with `Quickshell.screens`; ensure a later monitor gets a complete 2.4-second transition.
- [x] **Step 2: Run the focused test and verify the no-hold assertion fails** on the current `elapsed - 2.2` expression and the late-monitor assertion fails with per-window timers.
- [x] **Step 3: Update the login opacity curve** so the emblem begins fading in at elapsed zero, with no 2.2-second wait. Keep the separate logout fade-out, per-monitor `PanelWindow`, and existing Copland palette. Use elapsed wall time in one ShellRoot clock, bind component context for `Variants`, extend completion through 2.4 seconds after each newly available monitor, and log window opening and completion. End with an error log if no window appears after 7 seconds.
- [x] **Step 4: Run the login QML behavior tests.**

  Run: `python3 -B -m unittest discover -s tests -p 'test_copland_login.py' -v`

  Expected: the no-hold assertion passes and the monitor model and 3-second timeline remain present.
- [x] **Step 5: Record Task 2 complete in the ledger.** Defer its commit until the user tests the transitions and approves them.

### Task 3: Keep logout reliable when animation startup fails

**Files:**
- Verify/modify: `home/themes/copland/logout.sh`
- Modify: `tests/test_copland_logout.py`

**Interfaces:**
- Consumes: the existing logout Quickshell command and logind/Hyprland termination fallbacks.
- Produces: a logout action that terminates the session after animation completion, or still terminates it when Quickshell exits with an error.

- [x] **Step 1: Add `test_terminates_session_when_animation_fails`.** Make the fake Quickshell return non-zero; assert the script still calls `loginctl terminate-session` after the failed animation process.
- [x] **Step 2: Run the focused logout tests.**

  Run: `python3 -B -m unittest discover -s tests -p 'test_copland_logout.py' -v`

  Expected: the failure-path test and existing missing-session-ID/fallback tests pass. If the new test passes before a code change, preserve `logout.sh` unchanged.
- [x] **Step 3: Bound the failure path** with an 8-second Quickshell timeout while preserving the order of session termination; verify a process that never opens a window still reaches logind/Hyprland fallback.
- [x] **Step 4: Record Task 3 complete in the ledger.** Defer its commit until the user tests the transitions and approves them.

### Task 4: Document and validate both monitor and session transitions

**Files:**
- Modify: `home/themes/copland/README.md`

**Interfaces:**
- Consumes: the login and logout flows from Tasks 1–3.
- Produces: current session documentation and a passing Home Manager/NixOS build.

- [x] **Step 1: Update the README** to say the login overlay starts on `hyprland.start`, follows monitors as they become available, and no longer polls for a monitor before opening.
- [x] **Step 2: Run all session unit tests and NixOS flake checks.**

  Run: `python3 -B -m unittest discover -s tests -p 'test_copland_login.py' -v`, `python3 -B -m unittest discover -s tests -p 'test_copland_logout.py' -v`, and `nix flake check path:/etc/nixos --no-update-lock-file`

  Expected: all tests and configuration checks pass.
- [x] **Step 3: Record Task 4 complete in the ledger.** Defer its commit until the user tests the transitions and approves them.

### Hardware acceptance after the implementation tasks

After applying the test generation and logging in, observe login and logout on both monitors. Confirm the overlay appears without monitor polling, logout ends the session after its animation, and transition diagnostics remain in the Quickshell instance log. Boot and shutdown status remain available in the persistent system journal.

After the user confirms this hardware test, commit the reviewed implementation changes.
