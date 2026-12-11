## Teak CircleCI Orb

Development requires that you have the circleci CLI installed. `brew install circleci`

### Testing

`rake test` validates the orb and the repo's own `.circleci` configs, runs shellcheck, and runs the script tests and specs. CI runs it on every push.

### Publishing

CI publishes, as a setup workflow (dynamic config). Every push runs `test`. A push to `master` then runs `test` -> `publish` -> `gate`:

* `publish` pushes the commit to `teak/sdk-utils@dev:<sha>` and `dev:alpha`.
* `gate` reads the commit **subject** (not the body) for `Promote to: patch|minor|major`. No marker: the workflow ends green, with no hold. An unknown value (`Promote to: 1.2.0`) fails. A valid bump continues into `.circleci/promote.yml`.
* There, `notify` posts to Slack alongside `hold`, a manual approval in CircleCI. Nothing waits on `notify`, so a Slack failure can't block approval.
* `promote` runs once `hold` is approved: `rake promote:<bump>[<sha>]`, promoting that commit's `dev:<sha>`.

Consumers pin `@1`, so a promote reaches every SDK and docs pipeline at once. A default "Merge pull request #N" commit never carries the marker. To ask for a promote, edit the merge-commit title to `Promote to: patch`, squash-merge with that as the PR title, or push a commit to `master` with that subject. Setup workflows can't be rerun, so a red `gate` is fixed forward with a new commit.

`publish`, `gate` and `promote` run in the `CircleCI` context, whose `CIRCLE_API_TOKEN` must be allowed to publish `teak/sdk-utils`. `notify` runs in the `Slack` context. Only `master` jobs get the `CircleCI` context. The `circleci` CLI pin is duplicated in `.circleci/config.yml` and `.circleci/promote.yml`; a spec checks they match.

#### Break-glass

From a laptop, `rake publish` publishes to `dev:alpha`, and `rake promote:patch` (or `:minor`, `:major`) promotes `dev:alpha` to production. `rake publish[label]` and `rake promote:patch[label]` use `dev:<label>`.
