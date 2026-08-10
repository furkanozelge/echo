# Claude Code — Kısa Kullanım Rehberi

Bu dosya senin için. Claude'un normal görevlerde bunu okumasına gerek yok.

## İlk AFK Başlatma
Proje kökünde Claude Code'a:

```text
Read CLAUDE.md, docs/STATUS.md, and the current milestone in docs/ROADMAP.md.
Inspect the existing project, then work autonomously from the earliest incomplete item as far as safely possible.

Follow the docs as source of truth, read only relevant context, do not implement backlog, keep scope small, run available Godot/headless tests, fix core errors before continuing, and never fake human/device validation.

Minimize manual Godot Editor work for me.

Before stopping, update STATUS.md and only genuinely earned ROADMAP checkboxes. Leave the project in the cleanest runnable/tested state possible. Do not push remotely.
```

Bu kadar. Oyunu promptta yeniden anlatma.

## Sonraki AFK Session
```text
Read CLAUDE.md and STATUS.md. Continue the active ROADMAP milestone autonomously. Follow the project docs, test your work, do not expand scope, and update STATUS.md before stopping.
```

## Tek Feature
```text
Continue only [MILESTONE / TASK]. Read the relevant project docs and files, implement the smallest testable slice, run relevant checks, and do not start the next feature.
```

## Bug
```text
Bug: [somut davranış]
Expected: [...]
Actual: [...]

Trace only the relevant systems, fix the root cause, add the smallest useful regression test, and do not refactor unrelated code.
```

## Yeni Fikir
```text
Evaluate this only as a future idea and add it briefly to BACKLOG.md if worthwhile. Do not implement it or change active scope:
[idea]
```

## Görsel Feedback
Screenshot/video ver ve:
```text
Real-device feedback: [somut sorun].
Read only the relevant DESIGN rules and implementation files. Make the smallest readability/feel fix; do not redesign unrelated visuals.
```

## Godot CLI Notu
Claude'un gerçekten çalıştırıp test edebilmesi için Godot executable erişilebilir olmalı.

İdeal:
- terminalden Godot komutu çalışıyor; veya
- executable'ın yolunu Claude'a bir kez söylersin.

Godot PATH'te değilse bütün diski taratmak yerine yolu bir kez ver.

Örnek:
```text
Godot executable: C:\...\Godot_v4.7.1-stable_win64.exe
Use this path for CLI/headless checks when needed.
```

macOS:
```text
Godot executable: /Applications/Godot.app/Contents/MacOS/Godot
```
