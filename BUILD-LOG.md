# Tavern Quest Board — Build Log

Hackathon: Gnome Tavern (DoraHacks), deadline 18 Dec 2026 08:00 WIB.
Realm: `gno.land/r/g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8/tavernboard`
Dev key (testnet only): gnokey `fngyuan`, `g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8`
Toolchain: gno/gnokey/gnodev v1.8.0, `~/.gno/bin`, GNOROOT=`~/.gno/src`
Testnet: Onyx / Test17, chain `onyx-1`, RPC `https://rpc.onyx.testnets.gno.land:443`

## 2026-12-01 — unit + realm tests (all pass)

- `gno test ./...` → **ok ./p/tavernboard, ok ./r/tavernboard** (14 tests:
  10 pure-package, 4 realm read-path + Render).
- `gno lint ./p/tavernboard` → clean. `gno lint ./r/tavernboard` →
  `could not import fmt` — tooling quirk, NOT code: a minimal out-of-tree
  package importing fmt fails lint identically, while `gno test`
  type-checks it fine and in-tree (GNOROOT examples) lint works.
  Realm compiles under `gno test`; lint result disregarded for r/.
- Fixes applied (all caught by tests / the Gno AGENTS.md security guide):
  - `std` is not an importable package in Gno v1.8.0; `std.GetOrigCaller()`
    does not exist. Caller auth now uses `cur.Previous().IsUserCall()`
    + `prev.Address()` (per docs/resources/effective-gno.md, "Verifying
    inbound Coin payments": IsUserCall, NOT IsUser — IsUser also accepts
    maketx-run ephemeral realms that can pre-consume the OriginSend
    envelope). `unsafe.OriginSend()` kept, paired with that guard.
  - Render sanitization: `gno.land/p/nt/markdown/sanitize/v0` cannot be
    fetched — `gno` tries to download it from mainnet RPC
    `https://rpc.gno.land:443` and the egress proxy breaks its TLS
    ("first record does not look like a TLS handshake"); copying the
    source into `~/.config/gno/pkg/mod/...` did not satisfy the resolver
    either. Replaced with own `EscapeInline`/`EscapeBlock` in the pure
    package (unit-tested, incl. markdown-injection quest title
    `Evil | [x](...) <script>` rendering escaped on board + quest pages).
  - `realm` is a builtin type — cannot be a local variable name
    (renderHelp renamed to `realmPath`).
  - Pure-package bug caught by tests: `Claim` on a cancelled quest
    returned ErrAlreadyClaimed; now returns ErrNotOpen.

## Faucet status (BLOCKER for Onyx deploy)

- Onyx faucet (`https://faucet.onyx.testnets.gno.land`, methods drip /
  checkClaim / claim) requires a valid hCaptcha token; all calls return
  `{"error":{"message":"invalid captcha request","code":-32600}}`.
  Sitekey `85609fa2-6ed6-4fe0-904c-2bae865ab6ec`.
- Unblock routes: (a) CapMonster hCaptcha solve — balance $0.00, Bre has
  not answered the $1 top-up proposal; (b) browser solve — parent
  browser task or Bre's phone. Dev key balance is 0 GNOT.
- DO NOT fake a deployment. Local gnodev verification below is the
  substitute until the faucet is unblocked.

## 2026-12-01 — gnodev end-to-end (local devnet)

- Fresh `gnodev local` (workspace `~/workspace/gnome-tavern`, premine
  fngyuan + carol 10,000 GNOT each) auto-deploys BOTH packages on boot
  (0 delivery failures) after the fmt fix below.
- Realm deploy tx (first manual deploy): `/azcbvM6d5pywGUT0FGjfDiOdtpqkHKJkM6TNVtpBrY=`
  (height 3, storage 27,611 bytes). gnoweb renders the board.
- `bash scripts/verify.sh` on a fresh devnet: **19 passed, 0 failed.**
  Full flow, all on-chain with exact balance checks:
  - Post quest #1 (2 GNOT escrow): `nj5E/3HFAn+wFn+cniz55FLepUzFrEtLNjOYa8m4fjA=`
    (2,000,000 ugnot fngyuan -> realm `g1afz9m76rthaj2qxlhzkx5g7ep9vj6ps0m3mpqy`)
  - Carol claims #1: `TMMXv6MfFilXqLvc+Chp8EVUYvtUi68s0odhPmaej7o=`
  - Rejected: poster re-claim ("quest is already claimed"), claimer
    complete ("only the poster can do this"), 0.5 GNOT post
    ("reward must be between 1 and 1,000,000 GNOT"), poster claiming
    own open quest #2 ("poster cannot claim their own quest")
  - Complete #1: `3HHV/Ee9jwsHvzofs3FxJPKY9kB7bkGmEzW1uThDRYU=` —
    carol 9,998,992,600 -> 10,000,992,600 ugnot (exactly +2,000,000),
    realm escrow 0 after payout.
  - Post #2 (1.5 GNOT): `U/pxbkZnxjzWfrxnKjd6KR6WhxnxhGcmQOU1RhfAX94=`;
    cancel #2: `k7js9jVxg0juO6XiBB20r/dcTxZzv6q8b3JZl4qS8fA=` —
    refund event exactly 1,500,000 ugnot to poster.
  - Post #3: `1I0tW8fblDO3+89vodlGOugGxfNqgv5pTz/AEOF1p+k=`; claim:
    `v8dpYjV/f7zE5ydFkmpgrGIrD5oS3s25TAM9KftzcAc=`; unclaim:
    `Vq8yT1pUVLXUKmW0R34Mfechh0AUf3epd5fMf293wBA=` — board shows
    "3 quests · 1 open · 1 done · 1 cancelled"; cancel #3:
    `WlsxGCaJdPzvEgRdmsSshHPgXxFzSmi2f1MNglDFEn8=`
  - Render pages live on gnoweb :8888: board, quest/1 (status done,
    2 GNOT, claimer shown), leaderboard (carol 2 GNOT), help (gnokey
    commands), unknown path falls back to board.
- KEY LESSON: **`fmt` does not exist in the Gno stdlib (v1.8.0)** —
  `gnovm/stdlibs/` has no `fmt` dir. `gno test` resolves it leniently
  (and `gno lint` fails on it), but the CHAIN's keeper rejects a realm
  importing it ("could not import fmt"). Real realms use
  `gno.land/p/nt/ufmt/v0` (ufmt.Sprintf) or plain concatenation.
  But `gno test` cannot fetch on-chain packages: it tries to download
  from mainnet RPC `https://rpc.gno.land:443` and the egress proxy
  breaks its TLS, and copying the source into
  `~/.config/gno/pkg/mod/...` does not satisfy the resolver. So the
  realm now uses ZERO external deps: `strconv`/`strings`/`time` +
  concatenation only. This is the correct design for this VM anyway.
- `gnokey maketx call`: `-args` is repeatable, ONE value per flag
  (`-args "a" -args "b"`); two bare values after one `-args` breaks
  arg parsing (usage error, no message). Bool flags need `=true`
  when a value follows (`--broadcast true` breaks parsing).
- `gnokey qeval` is not a subcommand in v1.8.0; balances via
  `gnokey query bank/balances/<addr>`; views verified via gnoweb Render.

## 2026-12-01 — frontend + GitHub + demo video

- Frontend (`frontend/index.html` + `app.js` + `style.css`, no build
  step): live board via Onyx RPC `abci_query` `vm/qrender`
  (Onyx RPC sends `Access-Control-Allow-Origin: *`, verified by curl).
  Data is base64 markdown under
  `result.response.ResponseBase.Data`; a small built-in markdown
  renderer (headings, bold, italic, code, tables, links, lists)
  renders it, `:quest/1` / `:leaderboard` / `:help` links navigate
  in-app. Fallback: embedded gnoweb iframe + gnokey command generator
  (post/claim/complete commands, copy button). `?rpc=<url>` override
  for local devnet demos. Verified in a real browser against the
  local devnet: status "live", board table with quest #1 done, command
  generator output matches the verified gnokey syntax.
- `scripts/deploy.sh` written for Onyx (addpkg pure package then
  realm, polls GPAS until the realm renders). NOT run — faucet blocked.
- GitHub: https://github.com/sawi57003-ops/tavern-quest-board
  (public, 17 files, all HTTP 201 via gh-api contents API).
- Demo video: `demo/demo.mp4` (69s, 1280x900, 1.3 MB) — screen
  recording (Xvfb :99 + extracted Chrome 158 + xterm) + TTS narration
  (34.9s, `demo/narration.mp3`). Segments: gnoweb board + help,
  terminal post/claim/complete with real tx hashes, board after flow
  (1 done), frontend live board + command generator. Verified frame
  by frame. Fixes found while recording: help page quoted a gas fee
  (3000ugnot for 5,000,000 gas) below the 1ugnot/1000gas floor —
  corrected to 1000000ugnot/10000000 (matching the verified commands);
  frontend renderer lacked italics (`_..._` showed literally) — fixed.
- Onyx deploy STILL BLOCKED (faucet hCaptcha, no test GNOT). Everything
  else is done; the only remaining step for the DoraHacks submission is
  the faucet solve + `bash scripts/deploy.sh` + the submission itself
  (parent does the DoraHacks submit).
