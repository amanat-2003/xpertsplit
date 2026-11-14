## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

## 5. Project-Specific Guidelines

**1. Core Rules & Setup**
* **State & Routing:** Strictly use `provider` and `go_router`.
* **Permissions:** Use `permission_handler` for any runtime permission a feature needs (camera, storage, notifications, etc.). Handle denial and permanent denial gracefully (explain why, then link to app settings). Only add a permission when a feature actually requires it.
* **Global Errors:** Implement global error-handling (e.g., Snackbars) for network, auth, storage, and file system failures.
* **Cancellable Isolates (Crucial):** Heavy CPU/IO tasks (e.g., large file processing, report or export generation) MUST run in background isolates. Because these must be cancellable via UI, **do NOT use `compute` or `Isolate.run`**. Explicitly use `Isolate.spawn` with a `ReceivePort` so you can call `isolate.kill()` if the user cancels.

**2. Architecture & Structure**
* **Feature-First:** Organize by feature (`lib/features/auth`, `lib/features/settings`, etc.), containing dedicated models, repositories, providers, views, and utils.
* **Core Foundation:** Use `lib/core/` strictly for global config, constants, themes, and global utils.
* **Root Separation:** Use `main.dart` *exclusively* for entry point and initializations (e.g., backend client setup). Use `app.dart` for `MaterialApp` and Auth-Guard routing.
* **Modularization:** Strictly separate logic into minimal, single-purpose files.
* **Cross-Feature Placement:** Anything (widget, screen, provider, model, util, repository, dialog, helper) imported by **more than one feature** MUST live under `lib/core/` in the appropriate sub-folder (`widgets/`, `providers/`, `utils/`, `constants/`, `theme/`, etc.) — never inside any single `features/<x>/` directory. Before creating a file under `features/`, ask: "Will this be reused outside this feature?" If yes, place it in core from the start. When refactoring, search for any feature-folder file imported across feature boundaries and relocate it to core.

**3. Performance & State**
* **Separation of Concerns:** Completely isolate business logic and DB operations in Provider/Repository layers. The UI layer must remain blind to them.
* **Granular Rebuilds:** Target specific widget rebuilds (e.g., via `Consumer`). Avoid refreshing entire screens.
* **Memory Management:** Aggressively use `const` constructors. Always override `dispose()` to clear controllers, streams, and timers to prevent memory leaks.

**4. UI & Clean Code**
* **Modern UI & Layout:** Keep it edge-to-edge, clean, and beautiful. Use relative sizing (`Expanded`, `LayoutBuilder`) over hardcoded pixels. Apply glassmorphism (`BackdropFilter`), dynamic theming for accents, and oversized, bold typography.
* **Premium Animations:** Replace static flows with fluid UX using Shimmer loaders, Hero animations between screens, parallax scrolling, interactive assets (Rive/Lottie), and bouncy tap micro-interactions (`Transform.scale`).
* **Smart Components:** Use Draggable Bottom Sheets instead of full-screen pop-ups. Implement custom pull-to-refresh indicators, sticky headers (`SliverPersistentHeader`), contextual FABs (hide on scroll), and gesture-driven navigation (swipe-to-dismiss).
* **Sensory Feedback:** Integrate tactile Haptic Feedback (`HapticFeedback.lightImpact()`) on toggles, successful actions, and button presses.
* **Widget Extraction:** Extract UI components into `StatelessWidget` classes rather than helper methods.
* **Pure Build Methods:** Keep `build()` functions strictly pure (return UI only; zero API calls or state mutations).
* **Documentation & Linting:** Enable `flutter_lints`. Write minimal code with meaningful comments explaining the *why* (flow/logic), not just the *what*.

## 6. Git & GitHub Operations

When asked to perform any Git operations (such as committing or pushing), you MUST refer to and use the `git-commit-helper` skill. This skill is located in `.agents/skills/git-commit-helper/SKILL.md` (or the equivalent `.claude/` directory).

This skill contains CRITICAL guidelines on:
- Formatting the commit message structure (50-character subject, 72-character body).
- Documenting the AI context (the "why" and "alternatives considered" discussed in the chat).
- Agent-specific execution rules (e.g., Antigravity can commit directly, while other agents must provide copy-pasteable text to avoid inserting co-author headers).

Always review the `git-commit-helper` skill before generating commit messages or attempting to execute Git commands.