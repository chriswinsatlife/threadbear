# Agent guidance for threadbear

Threadbear is Mike's own agent app: a runner driving the official Claude Code and Codex
CLIs, and apps that talk to it. This file is the traps to avoid; each job's how-to is in
the doc that owns it ("Doing X? Read Y"). Put detail there and link it, not here.

- `runner/`: the runner (runner/README.md). The contract between it and the apps is
  docs/protocol/, a file per area; `docs/protocol.md` says which section is in which.
- `desktop/`: the GPUI app for Mac, Windows and Linux, the one Mike uses
  (desktop/README.md, docs/gpui-port.md). `app/` and `dock/`: the SwiftUI Mac app and
  BearDock, frozen (app/README.md). `features/`: their behaviour specs.
- `convex/`: the mirror other runners, the iPhone app (`ios/`) and the website (`web/`)
  read (docs/convex-backend.md, ios/README.md, docs/website.md). `site/`: the landing
  page, its own package; each release gets a What's new entry (docs/changelog.md).
- `docs/guide.md` is the user guide. `docs/archive/` holds finished plans, as history.
  The app was called Threadbare until 27 Oct 2026; old `THREADBARE_*` names still work.

This is written for Mike's copy. The machines it names (the M5, `bruce`, `cloud`,
`tinker-desk`) and paths under `~/dev/me` are his: in anyone else's copy (`origin` isn't
mikecann/threadbear) they don't exist, so check `origin` before any ssh or path here,
skip those steps and ask the user what they use. There, a release of
Mike's comes in through docs/bringing-in-updates.md, never a plain `git merge
upstream/main` (it skips the checks, and the release's new checks then fail every other
landing); one change they ask for by name can be cherry-picked.

## Never

- Never read or copy OAuth tokens or Keychain credentials; only spawn the official
  `claude` and `codex` binaries under Mike's own logins. Exception: a login's year-long
  token (`threadbear-token.json`) goes to that login's CLI, to Convex in the clear only when
  Mike picks it on a cloud token card (`cloudTokens.useMac`), and to another runner only
  sealed to that runner's key, when Mike switches on Use this Mac's Claude logins
  (`login-share.ts`). A Make one cloud token goes only to `boxes:setCloudToken`, never to
  disk or the log.
- Never kill processes you didn't start: T3 Code and other threads run the same CLIs.
- Never restart the live runner (`deploy-runner.sh --now`, `install-runner.sh`,
  `tb restart` on it, `launchctl kickstart`, stopping its node): it ends your turn and
  stops other threads' work. If one is needed, tell Mike the exact command.
- Never run `app/restart.sh` or `app/install.sh`: they relaunch Mike's app in front of
  his work and throw away what he's typed.
- Transcripts, fixtures from real sessions, `tb export`s and shots of them, and
  `tb activity` are private: out of git (`.fixtures/` is ignored) and out of anything
  posted or sent, and deleted when done.
- Sentry hears only from what Mike really runs (installed apps, the runner's release on
  the real data dir, App Store and TestFlight iPhone builds), never from debug, dev, test or scripted
  runs, and never with user text. `THREADBEAR_SENTRY=off` turns it off; convex/ has none.
- No heavy work on Mike's Mac. Run the one test file you're on
  (`node --test test/unit/<name>.test.ts` in `runner/`); whole suites go through
  `./check.sh`, which sends them to a check host (a hook blocks `npm test` here). Rust
  builds and spec runs go through `desktop/scripts/remote.sh`; a build that must run
  here waits its turn in `scripts/one-build.sh`, so give it a longer timeout.
- Tests that hit a real model use the cheapest model, tiny prompts, a temp working
  folder and a temp runner data dir, never the real one.

## Tests that need the real screen

Before testing pointer, keyboard, window, or real-screen interaction, read [Tests that need the real screen](docs/agent_operating_reference.md#tests-that-need-the-real-screen).

## Where work goes

Before changing source, integrating changes, or running a development runner, read [Where work goes](docs/agent_operating_reference.md#where-work-goes).

## Changing behaviour

- Test first for anything non-trivial.
- The protocol is the contract: change its file in docs/protocol/ first, then both sides, and keep
  both sides tolerant of unknown fields and event types.
- Changing a threadbear tool's arguments: keep taking the old ones. A resumed session
  keeps the definition it first loaded and goes on calling the old form
  (docs/protocol/needs-you.md, "One reply").
- What every agent is handed (the threadbear tools, the standing instructions) has a byte
  budget, `runner/context-budget.json` (`context-budget.test.ts`). Before accepting
  growth, see if it can be shorter or go behind something agents look up.
- A thread is reached four ways: on this runner, another runner's through Convex
  (`runner/src/relay.ts`), the iPhone and the website (`convex/phone.ts`), and features
  have gone missing on all but the first. A new thread request needs a row in
  `runner/src/parity.ts`, a new kind of thing the desktop draws one in
  `runner/src/draw-parity.ts`; a change to what a thread shows (a card's field, a message, the
  done card) needs a scenario in `runner/test/unit/scenarios.test.ts`.
- A change to what the desktop app does gets a spec in `features/`; one to how the
  transcript folds keeps both golden test sets happy (`desktop/core/tests/golden`).
- Keep true: `docs/guide.md` (what a user sees or does); `docs/on-your-mac.md` (files
  outside the repo, timers, what it reads, network calls: a stranger's agent checks the
  code against it); `docs/forking.md` (where features live, anything of Mike's in the
  code; what only his setup needs goes in his runner.json). Patches here show in every
  fork: a chip for Mike's accounts needs a `when` only his Mac passes.
- Rust in `desktop/`: `cd desktop && cargo fmt --all` before committing (light, fine
  here). Clippy runs with `-D warnings`; an exception is `#[expect(clippy::x, reason =
  "...")]`, never a bare `allow` (desktop/README.md, "Lints").
- A branch from before a format commit (`.git-blame-ignore-revs`) lands across it by
  itself; on a real conflict, `scripts/replay-over-format.sh`.
- TypeScript: a promise is awaited, ends in `.catch`, or is marked `void` only when its
  failure truly doesn't matter. Don't hand-edit `eslint-suppressions.json`: `npx eslint
  <files> --suppress-rule <rule>` adds, `--prune-suppressions` removes.
- When Mike asks for a button or panel for a project, write a `.threadbear/patches/*.ts`
  patch (docs/protocol/patches.md, "Patches") with Edit or Write, not the shell, so it's trusted.

## The GPUI port

Before changing a desktop or Swift app, read [The GPUI port](docs/agent_operating_reference.md#the-gpui-port).

## UI

Before changing or reviewing an interface, read [UI](docs/agent_operating_reference.md#ui).

## Experiments

Before creating, promoting, or removing an experiment, read [Experiments](docs/agent_operating_reference.md#experiments).

## Other people's PRs and forks

Before processing external contributions or forks, read [Other people's PRs and forks](docs/agent_operating_reference.md#other-peoples-prs-and-forks).

## Doing X? Read Y

- Landing, borrowing, red on GitHub, syncing main, `package.json`: docs/thread-worktrees.md.
- `./check.sh` (check hosts, lint, a stuck `--desk` run), the dev runner, builds here:
  docs/dev-tools.md section 4. `tb` and its commands: section 3.
- Shipping a runner change, deploys, rollbacks, the launcher app: docs/dev-tools.md, "The
  runner updating itself". Driving the desktop app, real-thread and cursor bugs, freezes:
  desktop/README.md. The Swift app: app/README.md, "Rules for changing it". The iPhone
  app: ios/README.md. Real-screen tests: features/README.md. Parity: docs/parity.md, and the nightly screenshot run (Mike's only): docs/parity-run.md.
