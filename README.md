## Teak CircleCI Orb

Development requires that you have the circleci CLI installed. `brew install circleci`

### Testing

`rake test` validates the orb and the repo's own `.circleci` configs, runs shellcheck, and runs the script tests and specs. CI runs it on every push.

### Publishing

CI publishes, as a setup workflow (dynamic config). Every push runs `test`. On `master`, `publish` and `gate` follow it:

* `publish` pushes the commit to `teak/sdk-utils@dev:<sha>` and `dev:alpha`.
* `gate` reads the commit **subject** (not the body) for `Promote to: patch|minor|major`. No marker: the workflow ends green, with no hold. An unknown value (`Promote to: 1.2.0`) fails. A valid bump continues into `.circleci/promote.yml`.
* In `promote.yml`, `notify` posts to Slack alongside `hold`, a manual approval job in CircleCI. Someone approves `hold` in CircleCI, and the Slack notice links to it. Nothing waits on `notify`, so a Slack failure can't block approval.
* `promote` runs once `hold` is approved: `rake promote:<bump>[<sha>]`, promoting that commit's `dev:<sha>`.

A default "Merge pull request #N" commit never carries the marker. To ask for a promote, edit the merge-commit title to `Promote to: patch`, squash-merge with that as the PR title, or push a commit to `master` with that subject. Setup workflows can't be rerun, so a red `gate` is fixed forward with a new commit.

Who a promote reaches depends on the bump. Consumers pin `@1`, `@1.0` or `@0.7.0`. A patch reaches `@1` and `@1.0`. A minor reaches `@1` only. A major reaches none of them. `@0.7.0` never moves.

#### Setup

These are required for the pipeline to run. Nothing here is checked by the repo:

* `publish`, `gate` and `promote` run in the `CircleCI` context, whose `CIRCLE_API_TOKEN` must be allowed to publish `teak/sdk-utils`. Only `master` jobs get this context.
* `notify` runs in the `Slack` context.
* The project must allow dynamic config.

The `circleci` CLI pin is duplicated in `.circleci/config.yml` and `.circleci/promote.yml`; a spec checks they match.

#### Break-glass

For when CI can't publish. From a laptop, `rake publish` publishes to `dev:alpha`, and `rake promote:patch` (or `:minor`, `:major`) promotes whatever `dev:alpha` is right now to production. `dev:alpha` is the last thing published from anywhere, a later merge or another laptop, so check it before promoting. `rake publish[label]` and `rake promote:patch[label]` use `dev:<label>`.
