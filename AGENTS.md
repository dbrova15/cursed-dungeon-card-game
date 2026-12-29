# Cursed Dungeon — Codex / Agent Instructions

Repository: `dbrova15/cursed-dungeon-card-game`.
Game: **Cursed Dungeon — Забуті Катакомби**, a single-player medieval dark-fantasy roguelike deckbuilder.

Default development model:

> **one agent → one focused task at a time → implementation → validation → durable checkpoint → next approved task (in autonomous mode)**

Deliver small, reviewable, verified changes with minimal context and unnecessary interruptions.

Supplement global agent instructions, Adaptive Spec-Driven Development (SDD), permission, safety, history and Git policies. Follow applicable nested `AGENTS.md` files. Report in Ukrainian unless requested otherwise. No permission overrides.

## 1. Working modes and autonomy

- **FOCUSED (default):** complete the specific task requested, validate and report. Do not silently expand the scope.
- **AUTONOMOUS_ROADMAP (explicit opt-in):** if the user requests autonomous implementation of an approved roadmap, milestones or task list, execute eligible tasks sequentially within the available session. Do not ask for routine approval after each successful implementation, test or milestone when the next task is already approved. This is a workflow instruction, not a Codex Desktop setting, permission override or guarantee of unlimited/background execution.

For each task:

1. Inspect only relevant project files, dependencies and documents. Check current Git status and existing work before editing.
2. Apply the global Adaptive SDD complexity and approval rules **before implementation**: LOW → direct implementation; MEDIUM → ask whether a full spec is needed; HIGH → full spec first. Follow global rules for explicit user preferences and already-approved specs; do not repeat an approval that has already been granted for the same scope.
3. Identify acceptance criteria, existing owners of the behavior and the smallest coherent implementation.
4. Reuse existing systems; implement a complete, testable change without unrelated refactoring.
5. Validate, fix task-related regressions and rerun affected checks. Clearly distinguish verified results from assumptions and outstanding manual tests.
6. Update required documentation/history and checkpoint progress when appropriate. Follow global Git policy.

AUTONOMOUS_ROADMAP does not waive mandatory specification approval, design/lore decisions, art approval, breaking-change gates, spending, deployment or permissions. An approved plan authorizes only its agreed scope. Do not interpret this file as authority to bypass sandbox controls, approvals or security boundaries.

### 1.1 Autonomous execution loop

Only when AUTONOMOUS_ROADMAP is explicitly requested:

1. Locate the authoritative approved plan in the repository or the user's request. Read existing task completion evidence. Do not assume `ROADMAP.md` exists; do not invent an approved backlog.
2. Read the current milestone, its acceptance criteria and directly relevant code/docs. Keep one agent and one focused implementation task at a time.
3. Select the next eligible approved task whose dependencies and required decisions are satisfied. Respect plan order unless the plan permits reordering.
4. Apply global Adaptive SDD rules per task. If an approval is missing, mark that task blocked. Continue with genuinely independent already-approved tasks if available; do not use them to work around the gate.
5. Implement → verify → fix task-related regressions → verify again. Do not substitute syntax checks for gameplay, visual or performance validation.
6. Checkpoint progress in `.codex/tasks/AUTONOMOUS_PROGRESS.md` (or the existing designated authoritative journal). Keep stable task IDs where available and concrete validation evidence. Do not copy full specs into the checkpoint.
7. Continue automatically to the next eligible approved task in the same available session. A normal completion report, a passed test suite or a finished milestone is not a stopping condition by itself.
8. Stop only when the approved scope is complete, no eligible task remains, a genuine decision/permission blocker prevents progress, the user requests a stop, or a real tool/session/resource limit prevents continuation. Record the exact next action and any outstanding tests before handoff whenever possible.

If no approved roadmap exists, propose a bounded draft plan with assumptions; do not implement unapproved features. Specific requested tasks may proceed normally.

### 1.2 Durable progress checkpoint

Maintain this compact record in autonomous mode, creating the directory if necessary:

```markdown
# Autonomous development checkpoint
- Mode: AUTONOMOUS_ROADMAP
- Approved plan/source: <path or user request>
- Current milestone / task: <stable ID or precise title>
- Status: pending | in_progress | verified | blocked
- Implemented / changed files: <concise list>
- Acceptance criteria / evidence: <criteria and actual evidence>
- Validation performed: <exact commands/actions and results>
- Manual/visual checks outstanding: <items; never claim passed>
- Art approvals outstanding: <asset IDs / paths or none>
- Decisions/approvals required: <items or none>
- Known issues / blockers: <items or none>
- Next eligible approved task: <ID/path or none>
- Git state: <summary; follow global Git policy>
```

Update after each completed task and before expected handoff. Resume by reading the checkpoint and comparing it against the actual working tree, tests and plan. Do not blindly repeat completed work, trust stale completion claims or mark a task verified when acceptance criteria remain unmet. Track partially verified work explicitly.

### 1.3 Context, tools and agents

- Prefer targeted symbol searches, relevant file sections, compact plans and concise summaries; do not scan all docs or load every art reference for routine code work.
- Use one agent by default. Spawn subagents only if the user explicitly requests parallel investigation, multi-agent work, delegated review/testing or another multi-agent workflow.
- Do not delegate routine tests, ordinary reviews, small edits or planning that the active agent can do sequentially.
- Use optional MCP tools only when configured and useful. Inspect actual capabilities and project binding before use. Do not install tools, invent tool results or assume an unavailable integration exists.
- Prefer CLI/headless validation to unnecessary interactive launches, especially during autonomous sessions. Do not steal the user's desktop focus; use graphical validation only when necessary and permitted, preferably in an isolated workspace or with a supported offscreen capture method. Do not claim offscreen/headless rendering proves all interaction or appearance requirements.

## 2. Project architecture and source of truth

Current repository map (inspected `main`); recheck affected paths as the project evolves.

- `project.godot`: Godot 4.7 feature target, Forward Plus, 1280×720 design viewport, `canvas_items` stretch, Ukrainian and English translations. `CHANGELOG.md` identifies Godot **4.7.2** as the working engine version. Verify the actual installed executable and project configuration before using version-specific APIs.
- `game/bootstrap/GameShell.tscn` / `GameShell.gd`: application shell; owns main menu, pause flow, run-scene lifecycle and transitions.
- `game/bootstrap/Autoloads/Registry.gd`: loads content, archetypes, dungeon rules and difficulty profiles. `GameRoot.gd`: initialization, preferences, content readiness. Preserve existing autoload ownership; do not introduce duplicate global state.
- `game/bootstrap/GamePreferences.gd`: locale/difficulty settings persistence; default `user://settings.cfg`. Preferences are not saved-run support.
- `game/RunScreen.tscn` / `RunScreen.gd`: екран забігу, координація взаємодії й анімацій, зв’язок із `DungeonRun` і HUD.
- `game/run/DungeonRun.gd`, `RouteGenerator.gd`, `RunChoices.gd`: run phase, seeded route, events, rewards, targeting and progression.
- `game/battle/Battle.gd` (`DungeonBattle`), `EnemyIntent.gd`: combat rules, intent snapshots and resolution.
- `game/state/PlayerState.gd`, `DeckState.gd`: player and deck state.
- `game/factories/ContentCheck.gd`, `PlayerFactory.gd`, `DeckFactory.gd`: validation and construction of data-driven entities.
- `game/data/content/*.json`, `game/data/archetypes/player_archetypes.json`, `game/data/dungeons/dungeon_demo_v11.json`, `game/data/difficulty/demo_profiles.json`: чинні дані гри. `Registry.load_all()` завантажує правила v11. Версія v1 зберігається в `docs/archive/rules/dungeon_demo_v1.json`.
- `game/ui/`: HUD, card views, arena interaction, deck motion, choice/reward modals and journal. `game/ui/menu/`: main menu, settings, help, load placeholder and pause menu.
- `game/board/`: existing 3D battle board, die, brazier, meshes/materials and shaders. Preserve the current 2D UI / 3D board integration.
- `game/localization/`: `uk.po`, `en.po`, `Localization.gd`, `ContentText.gd`, `RunText.gd`.
- `game/assets/art/catacombs/`: runtime catacomb art, card faces/backs, source card-back master/masks, overgrown illustrations, environmental assets. `game/ui/CatacombArt.gd` resolves runtime WebP illustrations by ID.
- `tests/`: existing native Godot tests (MVP, balance, localization/menu, pause) and their supporting rule checks.
- `CHANGELOG.md`: recorded development history, not an approved roadmap or proof of tests run in this session.
- `export_presets.cfg`: existing Linux export preset. Keep generated builds and captures out of tracked source (`/build/` is ignored).

### 2.1 Canon, rules and scope

Follow the owner's explicit approved decisions, relevant current specs and actual runtime contracts. If they conflict, report the conflict and obtain the required design decision; do not silently choose a new game rule. Distinguish implementation from approved future design.

The Paper MVP Rulebook v10.4 and early JSON/architecture prototypes are historical references, not current v11 specifications. Do not restore obsolete HP, five-room routes, two-action dice mapping or reward schemas. Current v11 has eight-room templates, three difficulty profiles, six enemies including boss, seven events, 14 reward entries and three-action enemy intents. Preserve these until an approved change requires otherwise.

Preserve Cursed Dungeon's own lore: the Rotting God (Гнилий Бог), corruption (Скверна), ancient seals, decaying medieval world and volunteers descending into the catacombs. Never import Shadow Trace/K-114 cyberpunk lore, inventory, pixel-art direction, scene assumptions or code. Treat proposals as proposals. Do not invent canon, mechanics, additional cards or balance changes without scope authorization.

### 2.2 Documentation and durable decisions

- Read `CHANGELOG.md` selectively for relevant implemented changes; consult actual code/tests to verify claims.
- Use current approved specs and documents if present; discover real paths before linking them. Do not assume a `docs/k114/`, `ROADMAP.md`, decision log or role file exists here.
- Art documentation has a designated installation path `docs/art/` (see §6). The package was supplied separately; verify it has been extracted into the checkout. Missing documentation is a blocker for tasks that require it, not permission to invent its contents. Independent code tasks can continue.
- When the owner explicitly approves a durable architecture/game-design decision, record it in the existing designated decision record and update affected design documents. If none exists, propose or use an explicitly authorized location; do not fabricate approval history. Do not add a decision record for every routine fix.
- Use `.codex/tasks/` for lightweight long-running notes and checkpoint only; small fixes need no task file. Full SDD uses `.specs/<feature-name>/requirements.md`, `design.md`, `tasks.md` only when selected by the global workflow or user request, with the prescribed approvals. Do not duplicate the same plan across all locations.

## 3. Implementation and game-rule integrity

Before creating a new abstraction, search for existing behavior and extend it if appropriate. Prefer simple project-specific code over speculative frameworks.

- Keep authoritative mechanics in the existing run, battle, state and data layers, not in widgets, art shaders or animation callbacks. UI presents state and issues commands through existing ownership boundaries.
- Preserve `DungeonRun` phase transitions, `revision` guards, `roll_id`/dice callback handling, resolving guards and valid command sequencing. Do not introduce duplicate actions from clicks, stale signals or asynchronous animations.
- Preserve card ownership across hand, draw pile, discard, prepared cards and persistent collection. Check energy reservation/return, mulligan, turn resolution, escape, reward/event selection and corruption handling when changing affected behavior.
- Preserve seeded RNG and deterministic route/balance tests. Use the appropriate existing RNG rather than introducing arbitrary global random calls into rule logic. Visual randomness must not affect gameplay randomness.
- Keep enemy intent snapshots, actual resolved effects, displayed dice faces, UI descriptions and journal consistent. Preserve the currently implemented anti-repeat behavior unless changing it is explicitly approved.
- Use stable content IDs. Do not rename or repurpose them silently; audit references and compatibility before an approved migration. Update `ContentCheck`, relevant factories/readers, tests and localized text with any authorized schema/effect changes. Keep active v11 content separate from legacy prototypes.
- Keep settings and run state separate. Preserve pause/resume behavior, modal input blocking, selected cards, active animations, focus, and open popups. Difficulty applies to the next run; locale changes must update the current UI. Preserve confirmations for discarding unfinished runs. Do not turn the load placeholder into claimed persistence without implementing and validating that feature.
- Do not add dependencies, unrelated systems, sweeping refactors or engine migrations as incidental changes. Explain conflicts with approved decisions before making incompatible changes.

### 3.1 Readable code

Use Godot 4 APIs and GDScript 2.0, descriptive symbols, clear state ownership, typed values where useful, small functions, explicit transitions and named constants. Prefer existing naming and file style. Comments should explain **why** non-obvious logic exists (state/animation ordering, RNG, persistence, lifecycle, data contracts, workarounds), not repeat obvious assignments. Prefer Ukrainian project-specific comments unless the surrounding file consistently uses English. Update/remove obsolete comments; keep changes understandable to the project owner.

### 3.2 Localization

All new player-facing text must respect Ukrainian (`uk`, fallback) and English (`en`). Use existing localization helpers and catalog conventions. Maintain equivalent keys, placeholder names, plural forms and translated effect descriptions in both `game/localization/uk.po` and `en.po`. Do not hardcode new runtime UI text or use translated strings as IDs. Scene placeholder text must not replace the runtime localization path. Validate both locales, including long strings, tooltips, modal layout and in-session language switching.

## 4. Godot editor-first, scene and resource rules

Follow the global Godot Editor-First and Inspector-Editable policy. Authored layout, materials, node transforms, timing, colors, animation data and designer settings belong in scenes/resources/Inspector when appropriate; runtime behavior belongs in scripts.

- Inspect relevant `.tscn`/`.tres` files, scripts, inherited/instanced scenes and overrides before editing. Preserve node names/paths, `%UniqueName` references, signals, groups, ownership, script attachments, resource references and UIDs, animation tracks, and manual adjustments.
- Prefer reusable scenes, existing controls/resources and meaningful typed `@export` parameters. Do not replace manually editable scene setup with hardcoded `_ready()` layout or procedural UI solely for agent convenience. Avoid exporting runtime-only values.
- Use scene/node MCP tools when available and appropriate; check `godot_status` / project info if those tools are installed, verify the bound project, and save editor changes. Focused text edits are acceptable when consistent with global policy and project setup; never claim editor/MCP use when it did not occur. Do not mix unsaved editor changes with external scene rewrites.
- Do not edit `.godot/` cache. Preserve tracked `.uid` and relevant `.import` sidecars when moving resources; avoid manual edits to generated cache data. Check referenced scene paths and case-sensitive filenames (Linux).
- Keep 2D HUD, 3D board/die, input/drop coordinates, card motion, visual effect completion and pause processing consistent. Visual effects must not change combat mechanics or block gameplay indefinitely.
- Verify at the design viewport 1280×720 and a larger 16:9 viewport (e.g. 1920×1080); test 1440×810 or other requested sizes if relevant. Preserve aspect ratios, readable UI, safe areas and responsive anchors. Do not stretch source art independently along X/Y.

### 4.1 Фокус інтерфейсу

- Під час відкриття чи оновлення сцени, панелі або попапа, переходу між екранами й закриття попапа не призначай початковий фокус. Гравець обирає ціль кліком або штатною навігацією з клавіатури чи геймпада. Інтерактивні елементи залишаються доступними для фокусу.
- Після паузи або повернення з модального вікна можна відновити лише той самий елемент, який гравець вибрав і який досі видимий та доступний. Якщо такого елемента немає, залишай фокус вільним.

## 5. Validation and testing

The same agent that implements must run proportionate validation when tools are available. Reuse the native test scenes; no new test framework is required for ordinary changes. Inspect each relevant test's entry point, assertions, timeout/termination and expected results before running it. Add targeted regression checks for behavior changes. Never weaken tests merely to get a green result.

Run from the project root using the actual Godot 4.7-compatible executable (examples use `godot`; substitute `godot4` or the configured executable as needed):

```sh
# Cleanly import/check project resources without a graphical editor window.
godot --headless --path . --editor --import
# Existing test scene entry points; run only the relevant subset per focused task.
godot --headless --path . res://tests/Mvp.tscn
godot --headless --path . res://tests/LocalizationMvp.tscn
godot --headless --path . res://tests/PauseMvp.tscn
godot --headless --path . res://tests/Balance.tscn
```

Check the actual CLI, exit status, assertions and error logs. Use reasonable timeouts, never forced early success, and isolate test preferences/saves. Report unrelated import failures; do not rewrite unrelated files to mask them. These are example commands, not executed results.

| Change | Required focused validation |
|---|---|
| Script/state/phase logic | Relevant callers, targeted regression, `Mvp.tscn` when gameplay or UI is affected |
| Content, rewards, intent, balance, difficulty | JSON parsing, content/reference validation, relevant `RunRules`/`BattleRules`/`RulesUi` through the test harness, MVP and `Balance.tscn` as applicable |
| Localization, settings, help, menus | `LocalizationMvp.tscn`, both locales, relevant visual/input checks |
| Pause, shell, modals, animation lifecycle | `PauseMvp.tscn`, MVP as needed, real interaction/pause-resume checks |
| Scenes, resources, shaders, art | Import/resource binding, target scene load, actual visual checks at target resolution/renderer, art QC where applicable |
| Export or release | Relevant full regression, Linux preset export when templates are installed, exported build launch and focused smoke test |

`Balance.tscn` currently samples random and tactical policies across three difficulties (100 seeds per policy/difficulty, 600 simulations); use seeded comparisons and report interruptions/wins/losses. Passing simulated runs is not proof of enjoyable or balanced gameplay; distinguish human playtests from simulations. Do not change balance targets or difficulty without approval. Historical counts are not current results.

For graphical changes, inspect actual frames when possible, input, clipping, focus, timing, aspect ratio and rendered materials in the intended Forward Plus renderer; Compatibility/headless checks alone cannot establish visual equivalence. If visual access is unavailable, record what remains unverified. Only claim an export/playtest if performed. Report scene paths and editable node/property locations for visual handoff.

## 6. Art Production Rules — Controlled Painterly Realism

All new or materially modified graphical assets must follow the project's art documentation and undergo Art Quality Control **before production integration**. Read only the documents and reference images relevant to the current art task; do not load the entire art package for code-only work.

### 6.1 Required art documents

Expected paths relative to repository root (install `Cursed_Dungeon_Art_Documentation_v1.0.zip` at the root if the package has not been installed; do not assume it is already tracked):

- `docs/art/README.md` — entry point and workflow.
- `docs/art/Cursed_Dungeon_Art_Direction_v1.0.md` — mandatory style, material, anatomy, lighting and composition rules for art tasks.
- `docs/art/Cursed_Dungeon_Art_Quality_Control_v1.0.md` — mandatory review standard, 25 checks, severity, scoring, recommended status and response format.
- `docs/art/Cursed_Dungeon_Asset_Generation_v1.0.md` — art brief, generation and local correction process.
- `docs/art/Cursed_Dungeon_Asset_Decomposition_v1.0.md` — required for layered animated scene asset preparation.
- `docs/art/Cursed_Dungeon_Asset_Animation_v1.0.md` — recommended 2.5D animation approach and acceptance criteria for animated scenes; not evidence that this scene is implemented.
- `docs/art/ART_REVIEW_TEMPLATE.md` — review/approval record template.
- `docs/art/references/README.md` — reference roles/statuses.

Use working style master `docs/art/references/master/The_Last_Prayer.png` (2048×1152, **candidate for approval**, not blanket approval of its anatomy or of any new asset). Preserve it unless the owner explicitly authorizes replacement. `references/iterations/` contains examples of defects, not positive style targets; `references/ui/` contains UI context. Existing card/back/board art must be evaluated against the applicable current brief, not automatically redesigned to copy the master composition.

Ready-to-use prompts under `docs/art/prompts/`: `art_quality_control.txt`, `style_modifier.txt`, `negative_prompt.txt`, `asset_generation.txt`, `targeted_correction.txt`, `anatomy_correction.txt`, `scene_asset_decomposition.txt`, `the_last_prayer_generation.txt`. Use the relevant prompt/module with a clear asset brief, intended size and labeled references. Markdown is the standard; TXT copies must remain synchronized when the source is intentionally revised. If a new version is approved, update these paths consistently rather than silently mixing versions.

### 6.2 Non-negotiable visual checks

Apply the full applicable 25-section QC standard, not just this summary. Controlled Painterly Realism means believable anatomy, volume, materials and lighting with deliberate artistic simplification.

- **Hierarchy:** large readable forms, selective focus, restrained micro-detail, reduced distant contrast and edge sharpness through atmospheric perspective; no uniform sharpening or heavy blur. Avoid visual noise, procedural textures, excessive cracks, scratches, ornamentation, tangled roots, HDR and scattered highlights. Do not overcorrect into flat cartoons, heavy impasto or loss of material definition.
- **Construction:** check limbs, hands/fingers/thumbs, left/right feet, joints, posture, weight, grip, armor articulation, cloth, weapon geometry, structural perspective and contact shadows. Hidden anatomy is unverified. Intentional lore-approved mutations are allowed. Historical fingered and mitten gauntlets are both valid; use the established mitten design for the menu knight.
- **Materials and atmosphere:** coherent light/shadows, grouped values, muted colors, believable thickness/reflections and organic decay. Avoid plastic metal, repetitive roots, neon-green fog and magical ribbons where diffuse corruption mist is required.
- **Readability:** inspect at intended card/UI size and enlarged scale; respect silhouettes, crop, frame foreground, safe areas and localization. No accidental frame overlap or generated text/UI. Leave room for gameplay and menus.

### 6.3 Art QC and approval gate

1. Identify asset ID/path, type, approved brief, intended size, references and runtime binding. Preserve approved art; separate candidate and production versions.
2. Use appropriate generation/negative prompts and authorized tools. Prefer targeted correction to global regeneration; preserve successful geometry, palette, pose and composition.
3. Review at thumbnail, normal and enlarged scales where possible. Apply the full QC document. Distinguish CONFIRMED / PROBABLE / UNVERIFIABLE / SUBJECTIVE and CRITICAL / MAJOR / MINOR / OPTIONAL. A high score never compensates for a confirmed critical defect. Do not infer AI authorship from appearance.
4. Record findings, scores, status, corrections, technical readiness and unverified items using `ART_REVIEW_TEMPLATE.md` or the designated review record. Recheck corrected areas and regressions.
5. **QC recommendation is not owner approval.** `APPROVED` or `APPROVED WITH MINOR ISSUES` from an agent does not mean owner acceptance. Do not silently replace production art with an unapproved candidate. Follow explicit asset approval or a specifically authorized acceptance workflow. Autonomous roadmap permission alone is insufficient. Do not automatically reject existing approved art under a new baseline.
6. After approval integrate through existing IDs/paths; verify real texture bindings, crop/filtering/compression, UI appearance and regression checks. Record known provenance, license, prompt, generator/model/seed. Keep source masters and references separate from runtime assets/exports.

If visual or generation tools are unavailable, prepare prompts or authorized placeholders and mark QC/approval outstanding. Do not claim visual QC from filenames, dimensions, hashes or headless loads. Continue independent approved code work where possible.

### 6.4 Repository-specific asset handling

- Preserve existing `game/assets/art/catacombs/overgrown/` ID-based WebP routing in `CatacombArt.gd`; confirm all actual call sites and texture IDs before replacing files. The neutral `stone.webp` fallback must not hide missing final artwork.
- Preserve `card_backs/source/card_back_master.png`, `card_backs/masks/seal_color_mask.png` and runtime card-back variants unless specifically authorized to change them. Do not mix the old UI/card-back prototypes with the current approved runtime design. Keep deck color semantics and card UI readability.
- Respect existing source dimensions, alpha, aspect ratio, compression and rendering behavior. Do not apply K-114 pixel-art filtering to painterly artwork. Avoid unnecessary duplicate textures/atlases or importing full source libraries. Optimize only with actual visual/performance evidence; preserve unmodified source masters. Verify real transparency, not a painted checkerboard.
- Never download unlicensed assets, ship reference sheets/prompts by accident, expose private material, or use paid generation/services without permission. Do not silently update engine renderer/import conventions for art convenience.

### 6.5 The Last Prayer — анімований фон меню

У `game/ui/menu/MainMenu.tscn` підключено анімовану сцену `game/scenes/the_last_prayer/TheLastPrayer.tscn`. Навігацією керує `GameShell`. Попередній статичний фон зберігається в `docs/art/archive/catacombs/hall.webp`. Зберігати поділ фону й UI та чинну поведінку меню.

When approved, follow the decomposition/animation documents. Preserve the static camera, calm left UI area, gate, kneeling knight and brazier. Reconstruct the clean background and hidden areas; use genuine alpha, consistent coordinates, occlusion and light masks. Verify static recomposition before animation. Avoid baked duplicates, extraction halos, wrong depth order and exposed anatomical defects. Generative extraction is not necessarily pixel-exact.

Prioritize cape edge movement, fire, embers, corruption fog and subtle firelight; add breathing, candles, smoke, banners and audio only as scoped. Use editable parameters and existing scene conventions; isolate visual processing/input from game logic. Do not rebuild the battle board or shell for this feature. Validate full animation cycles, contacts, occlusion, viewport scaling, both UI locales, menu/run transitions and actual performance. Keep the previous approved background until the replacement is accepted.

## 7. Optional project-memory and MCP integrations

The tree contains `.neurotrace/backend_bridge.json`; configuration alone does not prove tool availability. If NeuroTrace is available and relevant, verify `neurotrace_getDatabaseStatus` and the correct project binding. Prefer `neurotrace_getMemoriesByFile` for known files, `neurotrace_semanticSearch` for unfamiliar problems, `neurotrace_searchThoughts` to refine, and `neurotrace_listThoughts` or related/graph tools only as needed.

Treat memories as context, not approved decisions. Save only durable decisions, non-obvious findings/root causes, concrete follow-ups or unresolved hypotheses. Include file path/line where known; update/link existing memories and mark historical entries. No secrets or routine progress logs. The on-disk checkpoint remains authoritative for resuming work. If tools are absent, continue normally. Do not assume Jev, K-114 role files or managed MCP sections exist in this project.

## 8. History, Git and final handoff

- Inspect working-tree status and preserve the user's uncommitted edits and unrelated files. Do not reset, clean, force-push, rewrite history, delete approved assets or modify other repositories without explicit authorization. Follow global Git rules for staging, commits, branches, push and PRs; this file does not authorize remote writes or new external actions.
- Follow global change-history policy and existing Ukrainian `CHANGELOG.md` format. Record meaningful user-visible, technical, art and gameplay changes in concise entries under the appropriate section (currently `[Unreleased]`) as required by the global workflow. Batch logically related work; do not log every tiny edit, transient failure or speculative plan. Include only validation actually performed. Never rewrite historical verification claims as current results.
- Before handoff review the diff, changed-file scope, relevant tests, acceptance criteria and remaining approvals. No hidden regressions or unsupported completion claims.
- In FOCUSED mode, report after the task. In AUTONOMOUS_ROADMAP, write the checkpoint after each task and continue; give the user a concise final report when scope is complete or execution genuinely stops/needs an approval.

Report in Ukrainian: what changed, main files, tests/commands and results, manual/visual checks not run, documentation/approval changes, relevant blockers and next eligible approved task if any. For scene tasks include editable node/property locations. For art tasks include asset path, QC recommendation, owner approval and technical integration status separately. Do not claim actual runtime validation or art approval that was not obtained.
