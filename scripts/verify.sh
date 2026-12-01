#!/usr/bin/env bash
# Tavern Quest Board — local end-to-end verification against gnodev.
# Prerequisites: gnodev running from ~/workspace/gnome-tavern with
#   -add-account fngyuan=10000000000ugnot -add-account carol=10000000000ugnot
# and the realm deployed (gnodev auto-deploys the workspace on boot, or run
#   gnokey maketx addpkg --pkgpath gno.land/r/g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8/tavernboard --pkgdir r/tavernboard ...)
# Usage: bash scripts/verify.sh
# Exit 0 only if every check passes. Testnet-only dev keys; no real funds.
# NOTE: quest IDs 1-3 are assumed, so run against a FRESH devnet
# (restart gnodev to reset state).
set -u
export PATH="$HOME/.gno/bin:$PATH" GNOROOT="$HOME/.gno/src"
PKG="gno.land/r/g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8/tavernboard"
REALM_ADDR="g1afz9m76rthaj2qxlhzkx5g7ep9vj6ps0m3mpqy"
FNG="g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8"
CAROL="g1nn86yaky2sklu74wztml2jxavm2tmff2wdn4tt"
REMOTE="http://127.0.0.1:26657"
WEB="http://127.0.0.1:8888/r/g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8/tavernboard"
PW="$(cat ~/.wallets/gno/password.txt)"
PASS=0; FAIL=0

ok()   { echo "PASS: $1"; PASS=$((PASS+1)); }
bad()  { echo "FAIL: $1"; FAIL=$((FAIL+1)); }
bal()  { gnokey query "bank/balances/$1" --remote "$REMOTE" 2>/dev/null | grep -o '[0-9]*ugnot' | grep -o '[0-9]*'; }
call() { # call <key> <func> [args...] ; prints tx output
  local key="$1" func="$2"; shift 2
  local a=(); for x in "$@"; do a+=(--args "$x"); done
  printf '%s\n' "$PW" | gnokey maketx call --pkgpath "$PKG" --func "$func" "${a[@]}" \
    --gas-fee 1000000ugnot --gas-wanted 10000000 --chainid dev \
    --remote "$REMOTE" --insecure-password-stdin "$key" 2>&1
}
callsend() { # callsend <key> <func> <send> [args...]
  local key="$1" func="$2" send="$3"; shift 3
  local a=(); for x in "$@"; do a+=(--args "$x"); done
  printf '%s\n' "$PW" | gnokey maketx call --pkgpath "$PKG" --func "$func" "${a[@]}" \
    --send "$send" --gas-fee 1000000ugnot --gas-wanted 10000000 --chainid dev \
    --remote "$REMOTE" --insecure-password-stdin "$key" 2>&1
}

# --- 1. post quest 1 (2 GNOT) ---
out=$(callsend fngyuan PostQuest 2000000ugnot "Fetch moonwater" "Bring 3 vials from the Moonwell")
echo "$out" | grep -q "TX HASH" && ok "post quest 1 (2 GNOT escrowed)" || bad "post quest 1: $out"
# --- 2. carol claims ---
out=$(call carol ClaimQuest 1)
echo "$out" | grep -q "TX HASH" && ok "carol claims quest 1" || bad "claim quest 1: $out"
# --- 3. negatives ---
out=$(call fngyuan ClaimQuest 1)
echo "$out" | grep -q "already claimed" && ok "poster cannot re-claim (already claimed)" || bad "re-claim not rejected: $out"
out=$(call carol CompleteQuest 1)
echo "$out" | grep -q "only the poster can do this" && ok "claimer cannot complete (not poster)" || bad "non-poster complete not rejected: $out"
out=$(callsend carol PostQuest 500000ugnot "Cheap quest" "too cheap")
echo "$out" | grep -q "reward must be between 1 and 1,000,000 GNOT" && ok "0.5 GNOT post rejected (below 1 GNOT min)" || bad "sub-min post not rejected: $out"
# --- 4. complete -> exact payout ---
before=$(bal "$CAROL")
out=$(call fngyuan CompleteQuest 1)
echo "$out" | grep -q "TX HASH" && ok "poster completes quest 1" || bad "complete quest 1: $out"
after=$(bal "$CAROL")
[ "$after" = "$((before + 2000000))" ] && ok "carol paid exactly +2,000,000 ugnot ($before -> $after)" || bad "payout wrong: $before -> $after (want +2000000)"
[ -z "$(bal "$REALM_ADDR")" ] && ok "realm escrow empty after payout" || bad "realm still holds escrow: $(bal "$REALM_ADDR")"
# --- 5. quest 2: own-claim rejected, cancel refunds ---
out=$(callsend fngyuan PostQuest 1500000ugnot "Sweep the floor" "Broom provided")
echo "$out" | grep -q "TX HASH" && ok "post quest 2 (1.5 GNOT)" || bad "post quest 2: $out"
out=$(call fngyuan ClaimQuest 2)
echo "$out" | grep -q "poster cannot claim their own quest" && ok "poster cannot claim own open quest" || bad "own-claim not rejected: $out"
before=$(bal "$FNG")
out=$(call fngyuan CancelQuest 2)
echo "$out" | grep -q "TX HASH" && ok "poster cancels quest 2" || bad "cancel quest 2: $out"
echo "$out" | grep -q "\"to\":\"$FNG\",\"coins\":\[{\"denom\":\"ugnot\",\"amount\":1500000}\]" && ok "cancel refunded exactly 1,500,000 ugnot to poster" || bad "refund event missing: $out"
after=$(bal "$FNG")
[ "$after" -gt "$before" ] && ok "poster balance grew after refund ($before -> $after)" || bad "poster balance did not grow: $before -> $after"
# --- 6. quest 3: claim then unclaim reopens ---
callsend fngyuan PostQuest 1000000ugnot "Polish the mugs" "All 40 of them" >/dev/null
call carol ClaimQuest 3 >/dev/null
out=$(call carol UnclaimQuest 3)
echo "$out" | grep -q "TX HASH" && ok "claimer unclaims quest 3" || bad "unclaim quest 3: $out"
curl -s "$WEB" | grep -q "Polish the mugs" && ok "board shows quest 3 open again after unclaim" || bad "board missing quest 3 after unclaim"
call fngyuan CancelQuest 3 >/dev/null
# --- 7. render pages ---
curl -s "$WEB:quest/1" | grep -q "done" && ok "quest page shows status done" || bad "quest page status"
curl -s "$WEB:leaderboard" | grep -q "2 GNOT" && ok "leaderboard shows carol 2 GNOT earned" || bad "leaderboard"
curl -s "$WEB:help" | grep -q "How to play" && ok "help page renders" || bad "help page"
curl -s "$WEB:nonsense" | grep -q "Tavern Quest Board" && ok "unknown path falls back to board" || bad "fallback"

echo "verify: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
