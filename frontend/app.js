// Tavern Quest Board — frontend (no build step, no dependencies).
// Live board via the Gno RPC (abci_query, vm/qrender). The Onyx RPC sends
// Access-Control-Allow-Origin: *, so a browser can query it directly.
// If the RPC is unreachable, we fall back to the embedded gnoweb page.
// Override the RPC with ?rpc=<url> (used for local devnet demos).
(function () {
  "use strict";

  var REALM = "gno.land/r/g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8/tavernboard";
  var GNOWEB = "https://latest.testnets.gno.land/r/g18823sy3l30j4tvsaezz0al60npwgwxtqg5p6k8/tavernboard";
  var DEFAULT_RPC = "https://rpc.onyx.testnets.gno.land:443";

  var params = new URLSearchParams(location.search);
  var RPC = (params.get("rpc") || DEFAULT_RPC).replace(/\/+$/, "");
  document.getElementById("rpc-url").textContent = RPC;

  var content = document.getElementById("content");
  var notice = document.getElementById("notice");
  var fallback = document.getElementById("gnoweb-fallback");
  var statusEl = document.getElementById("rpc-status");
  var currentPage = "";

  function hex(s) {
    var out = "";
    for (var i = 0; i < s.length; i++) out += s.charCodeAt(i).toString(16).padStart(2, "0");
    return out;
  }
  function b64decode(b64) {
    var bin = atob(b64.replace(/-/g, "+").replace(/_/g, "/"));
    var bytes = new Uint8Array(bin.length);
    for (var i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
    return new TextDecoder("utf-8").decode(bytes);
  }
  function esc(s) {
    return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
  }

  // Minimal markdown renderer: headings, bold, code, links, lists,
  // tables, horizontal rules, paragraphs. Enough for the realm's Render.
  function inlineMd(s) {
    s = esc(s);
    s = s.replace(/`([^`]+)`/g, "<code>$1</code>");
    s = s.replace(/\*\*([^*]+)\*\*/g, "<strong>$1</strong>");
    s = s.replace(/_([^_]+)_/g, "<em>$1</em>");
    s = s.replace(/\[([^\]]+)\]\(([^)]+)\)/g, function (m, text, href) {
      if (href.charAt(0) === ":") return '<a href="#" data-page="' + esc(href.slice(1)) + '">' + text + "</a>";
      return '<a href="' + esc(href) + '" target="_blank" rel="noopener">' + text + "</a>";
    });
    return s;
  }
  function renderMarkdown(md) {
    var lines = md.split("\n"), html = "", i = 0, inTable = false, inList = false, inPre = false;
    function closeBlocks() {
      if (inTable) { html += "</tbody></table>"; inTable = false; }
      if (inList) { html += "</ul>"; inList = false; }
    }
    while (i < lines.length) {
      var line = lines[i];
      if (line.indexOf("```") === 0) {
        if (inPre) { html += "</code></pre>"; inPre = false; }
        else { closeBlocks(); html += "<pre><code>"; inPre = true; }
        i++; continue;
      }
      if (inPre) { html += esc(line) + "\n"; i++; continue; }
      if (/^\s*$/.test(line)) { closeBlocks(); i++; continue; }
      if (/^#{1,3}\s/.test(line)) {
        closeBlocks();
        var level = line.match(/^#+/)[0].length;
        html += "<h" + level + ">" + inlineMd(line.replace(/^#+\s*/, "")) + "</h" + level + ">";
        i++; continue;
      }
      if (/^---+$/.test(line)) { closeBlocks(); html += "<hr>"; i++; continue; }
      if (/^\|/.test(line)) {
        var cells = line.split("|").slice(1, -1).map(function (c) { return c.trim(); });
        if (/^[\s:|-]+$/.test(cells.join(""))) { i++; continue; } // separator row
        if (!inTable) { html += "<table><thead><tr>" + cells.map(function (c) { return "<th>" + inlineMd(c) + "</th>"; }).join("") + "</tr></thead><tbody>"; inTable = true; }
        else { html += "<tr>" + cells.map(function (c) { return "<td>" + inlineMd(c) + "</td>"; }).join("") + "</tr>"; }
        i++; continue;
      }
      if (/^[-*]\s/.test(line)) {
        if (!inList) { closeBlocks(); html += "<ul>"; inList = true; }
        html += "<li>" + inlineMd(line.replace(/^[-*]\s*/, "")) + "</li>";
        i++; continue;
      }
      closeBlocks();
      html += "<p>" + inlineMd(line) + "</p>";
      i++;
    }
    closeBlocks();
    if (inPre) html += "</code></pre>";
    return html;
  }

  function showFallback(reason) {
    notice.classList.remove("hidden");
    notice.textContent = "Live RPC unreachable (" + reason + "). Showing the gnoweb mirror below — the board still works there, and the terminal commands below still work.";
    content.innerHTML = "<p>Could not reach the chain RPC. The gnoweb mirror is shown instead.</p>";
    fallback.classList.remove("hidden");
    statusEl.textContent = "unreachable";
  }

  function loadPage(page) {
    currentPage = page;
    document.querySelectorAll("nav button[data-page]").forEach(function (b) {
      b.classList.toggle("active", b.getAttribute("data-page") === page);
    });
    content.innerHTML = '<p class="loading">Loading from the chain…</p>';
    fallback.classList.add("hidden");
    var data = hex(REALM + ":" + page);
    var url = RPC + "/abci_query?path=" + encodeURIComponent('"vm/qrender"') + "&data=0x" + data;
    return fetch(url).then(function (r) { return r.json(); }).then(function (j) {
      var resp = j && j.result && j.result.response && j.result.response.ResponseBase;
      if (!resp || resp.Error) throw new Error((resp && resp.Log) || "empty RPC response");
      var md = b64decode(resp.Data);
      content.innerHTML = renderMarkdown(md);
      statusEl.textContent = "live";
    }).catch(function (e) {
      showFallback(e.message || "network error");
    });
  }

  // In-app navigation for :quest/1, :leaderboard, :help links.
  content.addEventListener("click", function (e) {
    var a = e.target.closest("a[data-page]");
    if (!a) return;
    e.preventDefault();
    loadPage(a.getAttribute("data-page"));
  });
  document.querySelectorAll("nav button[data-page]").forEach(function (b) {
    b.addEventListener("click", function () { loadPage(b.getAttribute("data-page")); });
  });
  document.getElementById("refresh").addEventListener("click", function () { loadPage(currentPage); });

  // RPC health first, then the board.
  fetch(RPC + "/status").then(function (r) { return r.json(); }).then(function (j) {
    var h = j && j.result && j.result.sync_info && j.result.sync_info.latest_block_height;
    statusEl.textContent = h ? "live · height " + h : "live";
  }).catch(function () { statusEl.textContent = "unreachable"; });
  loadPage("");

  // --- gnokey command generator ---
  var titleEl = document.getElementById("cmd-title");
  var descEl = document.getElementById("cmd-desc");
  var rewardEl = document.getElementById("cmd-reward");
  var keyEl = document.getElementById("cmd-key");
  var outEl = document.getElementById("cmd-out");
  function shellQuote(s) { return '"' + s.replace(/(["$`\\])/g, "\\$1") + '"'; }
  function updateCmd() {
    var reward = Math.max(1, Math.min(1000000, parseInt(rewardEl.value, 10) || 1));
    var ugnot = reward * 1000000;
    outEl.textContent =
      "gnokey maketx call -pkgpath " + REALM + " \\\n" +
      "  -func PostQuest -args " + shellQuote(titleEl.value) + " -args " + shellQuote(descEl.value) + " \\\n" +
      "  --send " + ugnot + "ugnot -gas-fee 1000000ugnot -gas-wanted 10000000 \\\n" +
      "  -chainid onyx-1 -remote " + DEFAULT_RPC + " " + (keyEl.value || "mykey");
  }
  [titleEl, descEl, rewardEl, keyEl].forEach(function (el) { el.addEventListener("input", updateCmd); });
  updateCmd();
  document.getElementById("cmd-copy").addEventListener("click", function () {
    var done = document.getElementById("cmd-copied");
    function show() { done.classList.remove("hidden"); setTimeout(function () { done.classList.add("hidden"); }, 2000); }
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(outEl.textContent).then(show, show);
    } else {
      var ta = document.createElement("textarea");
      ta.value = outEl.textContent; document.body.appendChild(ta); ta.select();
      try { document.execCommand("copy"); } catch (e) {}
      document.body.removeChild(ta); show();
    }
  });
})();
