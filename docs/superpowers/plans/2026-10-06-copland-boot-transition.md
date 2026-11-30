# Copland Boot Transition Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the blank/NixOS-branded GRUB-to-Plymouth pause with a Copland-branded handoff, show the boot animation promptly, and preserve the full diagnostic journal.

**Architecture:** Build a static Copland GRUB theme and splash from existing vector assets, then let the existing early Plymouth theme take over. Remove the Plymouth script comparison that consumes lowercase `r`; suppress raw systemd console status while leaving journald and the Plymouth relay enabled.

**Tech Stack:** NixOS modules and flakes, GRUB theme format, Plymouth Script, Python 3, NixOS VM tests with OCR.

**Spec:** `docs/superpowers/specs/2026-10-06-copland-boot-session-transitions-design.md`

## Global Constraints

- Preserve the GRUB menu, timeout, current-generation entry, previous-generation submenu, and recovery options.
- Do not change `gfxpayload=keep` without evidence that a change improves video handoff.
- Do not add packages or change installed packages.
- Preserve the existing 16-second minimum splash duration.
- Limit the 16-second minimum to boot loading; shutdown/reboot transitions use 4 seconds.
- Use early NVIDIA KMS in the initrd when the physical NVIDIA driver is enabled; the physical journal measured a 4.6–6.57 second framebuffer handoff. Keep NVIDIA modules out of the non-NVIDIA VM test.
- Keep the persistent journal as the complete diagnostic record.
- Do not change the greeter, application theme, Dock, or workspace behavior.
- Do not create implementation commits until the user tests the boot generation and approves it; commit only after that approval.

## Review Focus

- Current and previous GRUB entries, timeout, and recovery remain available; pin with option assertions in `copland-grub-theme`.
- Every path referenced by the GRUB theme exists in its output; pin with file checks in `copland-grub-theme`.
- `r` and `R` both survive Plymouth rendering; pin with OCR in `copland-boot`.
- CR/LF, ANSI escapes, and non-ASCII journal text remain one printable line; pin with `test_status_is_one_plain_bounded_line` and an explicit CR/LF assertion in `test_boot_status.py`.
- Hiding systemd console status does not disable the journal relay; pin with the `COPLAND_PROBE_FAILURE` journal assertion in `copland-boot`.

---

### Task 1: Build and select the Copland GRUB theme

**Files:**
- Create: `modules/boot/copland/grub-theme.nix`
- Create: `modules/boot/copland/grub/theme.txt`
- Create: `modules/boot/copland/grub/background.svg`
- Modify: `modules/boot.nix`
- Modify: `tests/checks.nix`

**Interfaces:**
- Consumes: existing `modules/boot/copland/{logo,orb,ripple,scanlines}.svg` assets and `pkgs.librsvg` already used by the Plymouth theme.
- Produces: a theme directory with `theme.txt` and its referenced files, plus a static `background.png` used by `boot.loader.grub.splashImage`.

- [x] **Step 1: Add the failing `copland-grub-theme` check** in `tests/checks.nix`. Assert `timeout == 5`, `configurationLimit == 10`, `timeoutStyle == "menu"`; assert the selected theme includes `theme.txt` with Copland styling, its background and `splashImage` exist, and measured NVIDIA KMS modules are preloaded into the initrd.
- [x] **Step 2: Run the focused check and verify it fails** because the active theme is still `pkgs.nixos-grub2-theme`.

  Run: `nix build path:/etc/nixos#checks.x86_64-linux.copland-grub-theme --no-link --no-update-lock-file -L`

  Expected: FAIL on the Copland theme assertion.
- [x] **Step 3: Build the theme and select it** in `modules/boot.nix`. Use `pkgs.runCommand` plus `pkgs.librsvg` to render `background.svg`; use a static navy/charcoal background, Copland emblem/title, readable menu colors, and the existing GRUB font/timeout conventions. Point both `grub.theme` and `grub.splashImage` to the generated assets; retain current menu settings and entries.
- [x] **Step 4: Run the focused check and verify it passes.**

  Run: `nix build path:/etc/nixos#checks.x86_64-linux.copland-grub-theme --no-link --no-update-lock-file -L`

  Expected: the GRUB theme and splash assets build, and all preserved menu-option assertions pass.
- [x] **Step 5: Record Task 1 complete in the ledger.** Defer its commit until the user tests the boot generation and approves it.

### Task 2: Preserve status text and start the boot animation promptly

**Files:**
- Modify: `modules/boot/copland/copland.script`
- Modify: `modules/boot/copland/default.nix`
- Modify: `tests/test_boot_status.py`
- Modify: `tests/test_copland_duration.py`
- Modify: `tests/copland-boot.nix`
- Verify: `modules/boot/copland/status.py`

**Interfaces:**
- Consumes: the existing Python journal relay and Plymouth status callbacks.
- Produces: intact `r/R` status text, an early-visible Plymouth emblem, and quiet systemd console output with journald still active.

- [x] **Step 1: Add the regression cases.** Extend `test_boot_status.py` with a CR/LF message containing `r` and assert normalization preserves the letter and emits one line. Extend `copland-boot.nix` with OCR for `Texto com r e R: Copland Navi`. Add a duration/theme assertion that the emblem has no 1.6-second hold. Assert the configured initrd and host systemd status flags in the VM.
- [x] **Step 2: Run the focused tests and verify the OCR regression fails** on the current Plymouth script while the Python relay's CR/LF normalization assertion passes.

  Run: `python3 -B -m unittest discover -s tests -p 'test_boot_status.py' -v` and `nix build path:/etc/nixos#checks.x86_64-linux.copland-boot --no-link --no-update-lock-file -L`

  Expected: the Python CR/LF case passes; the VM OCR cannot find the lowercase `r`.
- [x] **Step 3: Implement the fixes.** Remove the `"\r"` comparison from `clean_line` so it cannot match lowercase `r`; retain the existing Python `.isprintable()` normalization, covered by the explicit CR/LF test. Begin the Plymouth emblem animation at elapsed time zero instead of after 1.6 seconds. Add `rd.systemd.show_status=false` and `systemd.show_status=false` to the relevant kernel parameters without changing `quiet`, `udev.log_level=3`, journald, or the status relay.
- [x] **Step 4: Run the regression and duration tests.**

  Run: `python3 -B -m unittest discover -s tests -p 'test_boot_status.py' -v` and `python3 -B -m unittest discover -s tests -p 'test_copland_duration.py' -v`

  Expected: all tests pass; status text retains both cases of `r` and remains one line.
- [x] **Step 5: Run the Plymouth VM check and verify its OCR and journal assertions pass.**

  Run: `nix build path:/etc/nixos#checks.x86_64-linux.copland-boot --no-link --no-update-lock-file -L`

  Expected: OCR sees `Texto com r e R: Copland Navi`; the error remains in `journalctl`; Plymouth and its status relay still run.
- [x] **Step 6: Record Task 2 complete in the ledger.** Defer its commit until the user tests the boot generation and approves it.

### Task 3: Document and validate the assembled boot configuration

**Files:**
- Modify: `modules/boot/copland/README.md`

**Interfaces:**
- Consumes: the GRUB theme and Plymouth behavior from Tasks 1 and 2.
- Produces: a buildable, documented NixOS generation with the existing boot menu and journal diagnostics intact.

- [x] **Step 1: Document the new GRUB-to-Plymouth behavior and limits** in `modules/boot/copland/README.md`: Copland static image in GRUB, animation after initrd takes video, menu/recovery retained, raw console status hidden while journal and Plymouth status remain available, and NVIDIA framebuffer handoff still requires physical verification.
- [x] **Step 2: Run the relevant Python tests, Plymouth parser check, and complete flake checks.**

  Run: `python3 -B -m unittest discover -s tests -v`, `nix build path:/etc/nixos#checks.x86_64-linux.plymouth-script --no-link --no-update-lock-file -L`, and `nix flake check path:/etc/nixos --no-update-lock-file`

  Expected: all checks pass; the system build includes the Copland GRUB assets and all previous-generation choices.
- [x] **Step 3: Record Task 3 complete in the ledger.** Defer its commit until the user tests the boot generation and approves it.

### Hardware acceptance after the implementation tasks

Build the boot generation with `sudo nixos-rebuild boot --flake path:/etc/nixos#nixos`, then reboot when convenient. Verify the static GRUB image transitions to Plymouth on the NVIDIA host and consult `journalctl -b` if a blank interval or console messages remain; a VM cannot validate that physical framebuffer handoff.

After the user confirms this hardware test, commit the reviewed implementation changes.
