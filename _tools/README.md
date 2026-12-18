# Wiki maintenance helpers

This folder is not part of the wiki navigation. It keeps the synthetic demo logs and helper
scripts used to regenerate the screenshots and to check the wiki pages.

- `../assets/demo/` contains the synthetic logs loaded for the WPF, TUI and PowerShell captures.
- `capture-wpf.ps1` drives the release build of the WPF app through UI Automation and captures the
  WPF screenshots. The real `%APPDATA%\LumeLite\session.json` is backed up and restored.
- `make-annotated.ps1` creates the overview, timeline and scrollbar callout images from the raw
  captures.
- `UiHelpers.ps1` contains the shared UI Automation, mouse and image helpers.
- `check-wiki.ps1` checks page links, image links, headings and fenced code blocks.

The WPF and TUI captures need a built LumeLite checkout next to this wiki repository and an
interactive Windows desktop. TUI and PowerShell screenshots were captured in Windows Terminal.
All demo data is synthetic; do not replace it with production logs.
