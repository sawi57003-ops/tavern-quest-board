# 🍺 Tavern Quest Board

An on-chain bounty board for the **Gnome Tavern Hackathon** (DoraHacks, Gno.land). Anyone can post a quest with a GNOT reward held in escrow by the realm; anyone except the poster can claim it; the poster confirms completion and the realm pays the claimer. A poster can cancel an unclaimed quest for a full refund.

- **Realm:** `gno.land/r/g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8/tavernboard`
- **Pure package:** `gno.land/p/g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8/tavernboard`
- **Testnet:** Onyx / Test17 (`onyx-1`) — testnet only, no real funds.
- **Board:** https://latest.testnets.gno.land/r/g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8/tavernboard

## How it works

| Action | Who | What happens |
|---|---|---|
| `PostQuest` | anyone | Stakes 1–1,000,000 GNOT, escrowed by the realm |
| `ClaimQuest` | anyone except the poster | Locks the quest to one claimer |
| `CompleteQuest` | poster only | Realm pays the escrowed reward to the claimer |
| `UnclaimQuest` | claimer only | Releases the quest back to open |
| `CancelQuest` | poster only, while open | Full refund of the escrow |

Rules enforced on-chain: one claimer per quest; the poster can never claim their own quest; only direct user calls are accepted (`cur.Previous().IsUserCall()` — a relayed call cannot spend the escrow); only `ugnot` is accepted; calls that take no coins refuse sent coins. The board UI is rendered by the realm itself (`Render`), and user-supplied titles/descriptions are escaped before rendering so a quest cannot inject markdown or break the board tables.

## Play it

```sh
# Post a quest with a 2 GNOT reward (testnet!)
gnokey maketx call -pkgpath gno.land/r/g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8/tavernboard \
  -func PostQuest -args "Fetch moonwater" -args "Bring 3 vials from the Moonwell" \
  --send 2000000ugnot -gas-fee 1000000ugnot -gas-wanted 10000000 \
  -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 <your-key>

# Claim quest #1, then the poster completes it and the realm pays you.
gnokey maketx call -pkgpath gno.land/r/g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8/tavernboard \
  -func ClaimQuest -args 1 \
  -gas-fee 1000000ugnot -gas-wanted 10000000 \
  -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 <your-key>
```

Or open `frontend/index.html` — it reads the live board straight from the Onyx RPC (CORS is open) and generates the `gnokey` commands for you. No wallet, no build step.

## Layout

```
p/tavernboard/   pure rules: Board, Quest lifecycle, escrow math, escaping
r/tavernboard/   the realm: escrow + caller auth + Render UI (board/quest/leaderboard/help)
frontend/        static board client (index.html + app.js + style.css)
scripts/         deploy.sh (Onyx) · verify.sh (local gnodev end-to-end)
```

## Verify locally

```sh
# needs gno/gnokey/gnodev v1.8.0
gnodev local -add-account fngyuan=10000000000ugnot -add-account carol=10000000000ugnot
bash scripts/verify.sh   # 19 checks: full quest lifecycle + negatives + render
```

`gno test ./...` — 14 tests (10 pure-package, 4 realm read-path + Render, incl. a markdown-injection escaping test). See [`BUILD-LOG.md`](BUILD-LOG.md) for the full log, including the two real bugs the tests caught and the Gno gotchas (`fmt` is not a Gno stdlib package; `cur.Previous().IsUserCall()` is the correct caller guard).

## Status

- ✅ Built, unit-tested, and verified end-to-end on a local gnodev devnet (19/19 checks, exact on-chain balance proofs).
- ⏳ Onyx testnet deploy pending: the Onyx faucet requires an hCaptcha solve (see [`BUILD-LOG.md`](BUILD-LOG.md) — faucet section). `scripts/deploy.sh` is ready to run the moment test GNOT is available.
- Demo video: [`demo/demo.mp4`](demo/demo.mp4) (69s, screen recording + TTS narration, script in [`DEMO.md`](DEMO.md))

## License

MIT — see [LICENSE](LICENSE).
