# Demo script — Tavern Quest Board (69 seconds)

Narration is TTS (`demo/narration.mp3`, voice avocado_v2:MAI_03); video is a screen recording of the local devnet (gnoweb + terminal + frontend), never AI-generated video. Final cut: [`demo/demo.mp4`](demo/demo.mp4).

## Shots

1. **(0:00–0:10) The board.** gnoweb open on the realm: "Tavern Quest Board — 3 quests · 1 open · 1 done · 1 cancelled". Say what it is: an on-chain bounty board on Gno.land testnet.
2. **(0:10–0:30) Post a quest.** Terminal: `gnokey maketx call … PostQuest "Fetch moonwater" … --send 2000000ugnot`. Show the tx hash landing and the quest appearing on the board with "2 GNOT" in escrow.
3. **(0:30–0:50) Claim + complete.** Second key claims quest #1; the poster completes it. Show the payout: claimer balance +2,000,000 ugnot exactly, realm escrow back to 0.
4. **(0:50–1:10) The guards.** Three rejected calls, each with its error on screen: poster claiming their own quest, a 0.5 GNOT post (below the 1 GNOT minimum), a non-poster completing. Then a cancel refunding 1.5 GNOT exactly.
5. **(1:10–1:30) The frontend.** `frontend/index.html` reading the live board from the RPC, plus the command generator building the `gnokey` call. Close on the leaderboard page.

## Lines (TTS)

- "This is the Tavern Quest Board — an on-chain bounty board on Gno.land testnet."
- "Anyone posts a quest and stakes a GNOT reward. The realm holds it in escrow."
- "A traveller claims the quest, does the work, and the poster confirms — the realm pays the claimer, exactly two GNOT, no middleman."
- "The guards are on-chain: you cannot claim your own quest, you cannot post below one GNOT, and only the poster can complete or cancel — a cancel refunds in full."
- "The board itself is rendered by the realm, and the frontend reads it live from the chain."
