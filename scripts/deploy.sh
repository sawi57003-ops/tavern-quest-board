#!/usr/bin/env bash
# Tavern Quest Board — deploy to the Gno.land Onyx testnet.
# Prerequisites:
#   - gnokey key "fngyuan" (g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8) funded
#     with test GNOT from https://faucet.gno.land (hCaptcha required;
#     see BUILD-LOG.md — the faucet is the current blocker).
#   - gno/gnokey v1.8.0 on PATH, GNOROOT set to the gno source checkout.
# Usage: bash scripts/deploy.sh
# New packages start inert on Onyx and are enabled by the chain's automatic
# package approver (GPAS) after review; this script polls until callable.
set -u
export PATH="$HOME/.gno/bin:$PATH" GNOROOT="${GNOROOT:-$HOME/.gno/src}"
CHAIN="onyx-1"
REMOTE="https://rpc.onyx.testnets.gno.land:443"
ADDR="g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8"
PURE="gno.land/p/$ADDR/tavernboard"
REALM="gno.land/r/$ADDR/tavernboard"
PW="$(cat ~/.wallets/gno/password.txt)"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

bal() { gnokey query "bank/balances/$ADDR" --remote "$REMOTE" 2>/dev/null | grep -o '[0-9]*ugnot' | grep -o '[0-9]*'; }
echo "== balance of $ADDR: $(bal) ugnot (need faucet GNOT first if 0)"
[ -z "$(bal)" ] && { echo "BLOCKED: no test GNOT. Get some at https://faucet.gno.land first."; exit 1; }

addpkg() { # addpkg <pkgpath> <pkgdir>
  printf '%s\n' "$PW" | gnokey maketx addpkg --pkgpath "$1" --pkgdir "$2" \
    --max-deposit 10000000ugnot --gas-fee 1000000ugnot --gas-wanted 30000000 \
    --chainid "$CHAIN" --remote "$REMOTE" --insecure-password-stdin fngyuan 2>&1
}
echo "== deploying pure package $PURE"
addpkg "$PURE" "$ROOT/p/tavernboard" | grep -E "TX HASH|Error" || true
echo "== deploying realm $REALM"
addpkg "$REALM" "$ROOT/r/tavernboard" | grep -E "TX HASH|Error" || true

echo "== polling until the realm is callable (GPAS approval)…"
for i in $(seq 1 60); do
  data=$(python3 -c "print(('$REALM:').encode().hex())")
  if curl -s "$REMOTE/abci_query?path=%22vm/qrender%22&data=0x$data" | grep -q "Tavern Quest Board"; then
    echo "LIVE after ${i}0s:"
    echo "  gnoweb: https://latest.testnets.gno.land/r/$ADDR/tavernboard"
    echo "  realm:  $REALM"
    exit 0
  fi
  sleep 10
done
echo "NOT live after 10 minutes — the package may still await GPAS review."
echo "Check https://latest.testnets.gno.land/r/$ADDR/tavernboard later."
exit 1
