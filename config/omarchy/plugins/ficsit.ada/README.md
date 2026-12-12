# FICSIT ADA Plugin for Omarchy Quattro

Native [Omarchy 4.0](https://omarchy.org/) status bar widget and interactive control dashboard for the ADA AI assistant.

## Features

- **Status Bar Integration (`bar-widget`)**:
  - Live icon & status indication (`󱚣 ADA` / `󱚣`).
  - Active audio transmission detection (`isSpeaking`).
  - Distraction alert highlighting (`isDistracted`).
  - Quick-click actions:
    - **Left Click**: Open ADA Dashboard.
    - **Right Click**: Instant screen capture & OCR analysis (`ada look`).
    - **Middle Click**: Play random Satisfactory voice quote (`ada quote`).
- **Interactive Control Dashboard**:
  - Direct inquiry field (`ada ask <query>`).
  - Fast action buttons (`Observe Screen`, `Voice Quote`, `Focus Sprint 25m`, `Retrospective Review`).
  - Daily efficiency & work telemetry cards (`Active Time`, `First/Latest Active`).
- **IPC Support**:
  - `omarchy-shell ficsit.ada open` / `close` / `toggle`
  - `omarchy-shell ficsit.ada look`
  - `omarchy-shell ficsit.ada quote`
  - `omarchy-shell ficsit.ada ask "<query>"`
  - `omarchy-shell ficsit.ada refresh`

## Installation

```bash
# Deployed to:
~/.config/omarchy/plugins/ficsit.ada/

# Enable in bar:
omarchy plugin enable ficsit.ada --section right
```
