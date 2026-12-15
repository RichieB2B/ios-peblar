# Contributing

Thanks for your interest in improving EV Charge-R!

## Versioning

Every code change must increment the app and widget build number by updating `CURRENT_PROJECT_VERSION` in `PeblarControl.xcodeproj/project.pbxproj` for both Debug and Release configurations.

The authoritative rule for this lives in [`AGENTS.md`](AGENTS.md) so that automated coding agents
pick it up automatically. Update it there, not here.

## Before you open a pull request

- Run the test suite on the simulator destination documented in `AGENTS.md`
  and make sure it passes.
- Follow the surrounding Swift/SwiftUI style; the repo has no formatter config.
- If you touch localized strings, remember that
  `PeblarControlTests/FirmwareUpdateStatusTests` cross-checks
  `Localizable.xcstrings` against the vendored charger bundle in `Docs/ui/`.
  Update both sides in the same change, or the regression test will fail.

## Commit messages

- Keep the subject line short and imperative.
- If an LLM (AI assistant) contributed to your commit, record it with a
  `Co-authored-by:` trailer naming the LLM used (see `AGENTS.md`).

## Licensing of contributions

Unless you explicitly state otherwise, any contribution intentionally
submitted for inclusion in this project by you shall be under the terms and
conditions of the Apache License, Version 2.0, without any additional terms or
conditions — mirroring section 5 of the license.