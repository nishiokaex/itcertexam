# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# This project keeps the pstack model rule here (.claude/rules/pstack-models.md), not in ~/.claude/rules/.
# Use these lines for this project, and update this file when the settings change.
# defaults: 3
# budget: small (medium)
feature, refactoring: sonnet medium
bug-fix: sonnet medium
perf-issue: sonnet medium
hillclimb: sonnet medium
judgment and prose: opus medium
swarm workers: sonnet low
arena runners: opus low, sonnet low
arena cross-judge pool: opus low
interrogate reviewers: opus low, sonnet low
