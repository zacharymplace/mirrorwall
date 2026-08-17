# Observability

This repo emits local Hermes workflow traces to Langfuse Cloud
(`LANGFUSE_HOST` in `~/.config/hermes/langfuse.env`).

## Shared Standard

This repo follows the shared Hermes observability standard:

https://github.com/zacharymplace/hermes-observability

## Env

source ~/.config/hermes/langfuse.env

## Review Trace

node scripts/langfuse-review-trace.cjs

Expected trace name:

mirrorwall-review-run

## Standard Events

- command-result
- review-summary
- release-lineage
- final-disposition

## Standard Scores

- readiness
- risk
- confidence

## Local Loop

source ~/.config/hermes/langfuse.env
node scripts/langfuse-review-trace.cjs
bash scripts/github-ci-summary.sh
