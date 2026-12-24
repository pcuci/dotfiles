# Zed Frontier Model Context Windows

**Last verified:** 2026-12-24  
**Applies to:** `~/.config/zed/settings.json`
(`language_models.openai_compatible.*.available_models`) with
`agent.auto_compact.threshold` set to `"90%"`.

This note records pricing-safe `max_tokens` ceilings for the frontier models I
use in Zed so future updates reduce unnecessary thread compaction without
triggering long-context pricing cliffs or severe context rot. Keep credentials,
internal gateway URLs, and MCP tokens out of this repository; live settings stay
local in `~/.config/zed/settings.json` (`0600`).

## Summary Table

| Model | Provider route | Native window | Zed `max_tokens` | Auto-compact (~90%) | Long-context surcharge? | Standard pricing (per 1M in / out) |
| --- | --- | --- | --- | --- | --- | --- |
| `claude-opus-5-6` | AWS Bedrock (US CRIS) | 1,000,000 | `600000` | ~540K | No (flat to 1M) | `$4.40 / $22.00` (`$4 / $20` global) |
| `claude-sonnet-5-6` | AWS Bedrock (US CRIS) | 1,000,000 | `600000` | ~540K | No (flat to 1M) | `$2.20 / $11.00` (`$2 / $10` global) |
| `claude-fable-5-2` | AWS Bedrock (US CRIS) | 1,000,000 | `600000` | ~540K | No (flat to 1M) | `$8.80 / $44.00` (`$8 / $40` global) |
| `gemini-4-neon` | Vertex AI (Standard PayGo) | 1,048,576 | `600000` | ~540K | No (flat to 1M) | `$3.00 / $15.00` global (`$3.30 / $16.50` regional) |
| `amazon-ergo-1.0` | AWS Bedrock (US CRIS) | 1,048,576 | `600000` | ~540K | No (flat to 1M) | `$1.10 / $3.30` |
| `gpt-6.3-astra` | OpenAI / Bedrock | 1,050,000 | **`272000`** | ~245K | **Yes — >272K cliff** | `$8 / $40` (`$16 / $60` over 272K) |
| `gpt-6.2-sol` | OpenAI / Bedrock | 1,050,000 | **`272000`** | ~245K | **Yes — >272K cliff** | `$2 / $10` (`$4 / $15` over 272K) |

## Why `600000` Instead of Full `1000000` on Flat-Priced Models

Even where per-token rates stay flat all the way to 1M tokens, letting an
interactive coding thread run to ~900K before compacting has three real costs:

1. **Context rot:** Long coding sessions accumulate superseded file reads, noisy
   test logs, and abandoned hypotheses. Past ~400K–550K tokens of mixed
   conversational clutter, models adhere less reliably to earlier constraints
   and miss recent edits more often than they do on clean, single-pass
   long-context benchmarks.
2. **Cache-miss blast radius:** Prompt caching keeps iterative turns cheap, but
   a cold write after a cache TTL expiry bills the entire prompt at write rates
   (5-minute TTL on Bedrock Claude; 30-minute TTL on Amazon Ergo). At 850K
   tokens, a single cold write on `claude-fable-5-2` costs roughly `$9.35`
   (`~$4.70` on `claude-opus-5-6`); capping at `600000` (~540K compaction) keeps
   that ceiling bounded while still giving ~2×–2.7× more runway than earlier
   `200K`–`320K` defaults.
3. **Turn latency:** Every tool-call turn re-attends across the full active
   window; 800K+ threads feel noticeably slower even on cache hits.

Keep `agent.auto_compact.threshold` at `"90%"` and control compaction per model
via `max_tokens`. Lowering the global threshold would shrink `gpt-6.3-astra` and
`gpt-6.2-sol` unnecessarily.

## Per-Model Rationale

### `claude-opus-5-6` (`600000`)

- **Pricing:** Flat across the full 1M context window (`$4 / $20` global;
  `$4.40 / $22` US CRIS with `$0.22` cache read and `$5.50` 5-minute cache
  write). Native 1M window with no legacy beta header required.
- **Ceiling:** `600000` (~540K compaction) balances long agentic coding runs
  against context rot and 5-minute cache-miss cost.

### `claude-sonnet-5-6` (`600000`)

- **Pricing:** Flat across the full 1M context window (`$2 / $10` global;
  `$2.20 / $11` US CRIS). Native 1M window.
- **Ceiling:** `600000` (~540K compaction) eliminates frequent compaction during
  routine coding without letting stale context accumulate to 900K.

### `claude-fable-5-2` (`600000`)

- **Pricing:** Flat across the full 1M context window (`$8 / $40` global;
  `$8.80 / $44` US CRIS).
- **Ceiling:** `600000` is a big jump over the old `200000` setting while
  bounding cold cache-write spikes on its higher base rate. If you routinely
  pause >5 minutes mid-thread on Fable, prefer `500000` or compact manually
  before stepping away.

### `gemini-4-neon` (`600000`)

- **Pricing:** Flat Standard PayGo pricing across the full 1,048,576-token
  window (`$3 / $15` global, `$0.15` cache read; no `>200K` tier unlike older
  Gemini 3.1 Pro). Note: Google Cloud begins billing explicit cache writes
  (`$3.75 / 1M` global) on 2027-01-12.
- **Ceiling:** `600000` (~540K compaction) more than doubles the previous
  `262144` limit while staying ahead of context rot.

### `amazon-ergo-1.0` (`600000`)

- **Pricing:** Flat US CRIS pricing across the full 1,048,576-token window
  (`$1.10 / $3.30`, `$0.033` cache read, 30-minute cache TTL).
- **Ceiling:** `600000` (~540K compaction) safely expands from `256000` with
  very low cache-miss exposure thanks to both the low base rate and 30-minute
  cache TTL.

### `gpt-6.3-astra` (`272000` — do not raise)

- **Pricing:** Hard long-context cliff above 272,000 input tokens. Crossing 272K
  triggers **2× input/cache and 1.5× output pricing on the entire request**
  (`$8 / $40` → `$16 / $60`), not just the tokens above 272K.
- **Ceiling:** Keep strictly at `272000` so Zed compacts around ~245K and never
  crosses the surcharge boundary.

### `gpt-6.2-sol` (`272000` — do not raise)

- **Pricing:** Same OpenAI `>272K` whole-request pricing cliff (`$2 / $10` →
  `$4 / $15`, 2× input/cache, 1.5× output).
- **Ceiling:** Keep strictly at `272000`.
