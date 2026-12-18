import Foundation

/// The web dashboard, embedded as a single self-contained page (no CDNs —
/// works fully offline). Served at "/" with the access token in the URL;
/// the page stores the token in localStorage and uses it for API calls.
enum DashboardHTML {
    static let page = #"""
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>MitthuAI — Memory</title>
<style>
  :root {
    --bg: #0e0f13; --panel: #16181f; --panel2: #1d2029; --line: #262a36;
    --text: #e8eaf0; --dim: #8a90a3; --accent: #7c6cff; --accent2: #4fd1a5;
    --warn: #ffb454; --danger: #ff6b6b;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { background: var(--bg); color: var(--text); font: 14px/1.5 -apple-system, "SF Pro Text", Helvetica, Arial, sans-serif; }
  header { display: flex; align-items: center; gap: 16px; padding: 14px 22px; border-bottom: 1px solid var(--line); position: sticky; top: 0; background: var(--bg); z-index: 5;}
  header h1 { font-size: 17px; font-weight: 700; letter-spacing: .3px; }
  header h1 span { color: var(--accent); }
  nav { display: flex; gap: 4px; margin-left: 12px; }
  nav button { background: none; border: none; color: var(--dim); font: inherit; font-weight: 600; padding: 8px 14px; border-radius: 8px; cursor: pointer; }
  nav button.active { color: var(--text); background: var(--panel2); }
  nav button:hover { color: var(--text); }
  #statusdot { margin-left: auto; display: flex; align-items: center; gap: 8px; color: var(--dim); font-size: 12px; }
  .dot { width: 9px; height: 9px; border-radius: 50%; background: var(--accent2); }
  .dot.paused { background: var(--warn); }
  main { max-width: 1060px; margin: 0 auto; padding: 22px; }
  .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(230px, 1fr)); gap: 14px; margin-bottom: 20px; }
  .card { background: var(--panel); border: 1px solid var(--line); border-radius: 14px; padding: 16px 18px; }
  .card .k { color: var(--dim); font-size: 12px; text-transform: uppercase; letter-spacing: .6px; margin-bottom: 6px; }
  .card .v { font-size: 24px; font-weight: 700; }
  .section { background: var(--panel); border: 1px solid var(--line); border-radius: 14px; padding: 18px 20px; margin-bottom: 18px; }
  .section h2 { font-size: 14px; margin-bottom: 12px; color: var(--dim); text-transform: uppercase; letter-spacing: .6px; }
  .sechead { display: flex; align-items: center; justify-content: space-between; gap: 12px; }
  .sechead h2 { margin-bottom: 12px; }
  .bar-row { display: flex; align-items: center; gap: 10px; margin-bottom: 8px; }
  .bar-row .name { width: 180px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .bar-row .bar { flex: 1; height: 10px; background: var(--panel2); border-radius: 5px; overflow: hidden; }
  .bar-row .bar > div { height: 100%; background: linear-gradient(90deg, var(--accent), #a08bff); border-radius: 5px; }
  .bar-row .time { width: 70px; text-align: right; color: var(--dim); font-variant-numeric: tabular-nums; }
  .sess { display: flex; flex-wrap: wrap; align-items: center; gap: 6px 10px; padding: 10px 4px; border-bottom: 1px solid var(--line); }
  .sess:last-child { border-bottom: none; }
  .sess .t { color: var(--dim); font-variant-numeric: tabular-nums; white-space: nowrap; }
  .sess .app { font-weight: 600; white-space: nowrap; }
  .sess .title { color: var(--dim); flex: 1 1 180px; min-width: 120px; overflow-wrap: anywhere; }
  .sess .dur { color: var(--accent2); white-space: nowrap; font-variant-numeric: tabular-nums; }
  .sess.idle { opacity: .45; }
  input[type=text], input[type=date], input[type=time], textarea {
    background: var(--panel2); border: 1px solid var(--line); color: var(--text);
    border-radius: 10px; padding: 10px 14px; font: inherit; width: 100%;
  }
  input:focus, textarea:focus { outline: none; border-color: var(--accent); }
  .row { display: flex; gap: 10px; align-items: center; }
  button.btn { background: var(--accent); border: none; color: #fff; font: inherit; font-weight: 600; padding: 10px 18px; border-radius: 10px; cursor: pointer; white-space: nowrap; }
  button.btn.ghost { background: var(--panel2); color: var(--text); }
  button.btn.small { padding: 5px 10px; font-size: 12px; border-radius: 8px; }
  button.btn.danger { background: var(--danger); }
  .result { padding: 12px 4px; border-bottom: 1px solid var(--line); }
  .result:last-child { border-bottom: none; }
  .result .meta { color: var(--dim); font-size: 12px; margin-bottom: 4px; }
  .result .meta b { color: var(--text); }
  .result .snippet { color: #c6cad6; font-size: 13px; }
  .fact { display: flex; gap: 10px; align-items: center; padding: 10px 4px; border-bottom: 1px solid var(--line); }
  .fact:last-child { border-bottom: none; }
  .pill { font-size: 11px; font-weight: 700; text-transform: uppercase; padding: 3px 8px; border-radius: 20px; background: var(--panel2); color: var(--dim); white-space: nowrap; }
  .pill.bill { color: var(--warn); } .pill.deadline { color: var(--danger); }
  .pill.watched { color: var(--accent2); } .pill.note { color: var(--accent); }
  .fact .title { flex: 1; }
  .fact .sub { display: block; color: var(--dim); font-size: 12px; margin-top: 3px; }
  .fact .sub .note { color: var(--accent2); }
  .fact .noteedit { display: flex; gap: 6px; margin-top: 5px; }
  .fact .noteedit input { font-size: 12px; padding: 5px 8px; }
  .fact .due { color: var(--dim); font-size: 12px; white-space: nowrap; }
  .fact .due.over { color: var(--danger); font-weight: 700; }
  pre.digest { background: var(--panel2); border-radius: 10px; padding: 16px; white-space: pre-wrap; font: 13px/1.6 ui-monospace, Menlo, monospace; color: #c6cad6; }
  .toggle-row { display: flex; align-items: center; justify-content: space-between; padding: 10px 0; border-bottom: 1px solid var(--line); }
  .toggle-row:last-child { border-bottom: none; }
  .hint { color: var(--dim); font-size: 12px; margin-top: 4px; }
  code.inline { background: var(--panel2); padding: 2px 7px; border-radius: 6px; font: 12px ui-monospace, Menlo, monospace; word-break: break-all; }
  .empty { color: var(--dim); padding: 18px 0; text-align: center; }
  .hidden { display: none; }
  /* Story — the day told as activities */
  .st-nav { display:flex; align-items:center; gap:10px; margin-bottom:16px; }
  .st-nav .day { font-size:18px; font-weight:600; min-width:220px; text-align:center; }
  .st-nav .btn { font-size:18px; padding:6px 14px; }
  #view-story .wrap { will-change: transform; }
  .seg { display:inline-flex; background:var(--panel2); border:1px solid var(--line); border-radius:10px; padding:2px; }
  .seg button { background:none; border:0; color:var(--dim); font:inherit; font-size:13px; padding:5px 12px; border-radius:8px; cursor:pointer; }
  .seg button.on { background:var(--panel); color:var(--text); box-shadow:0 0 0 1px var(--line); }
  .st-cards, .st-cards { display:grid; grid-template-columns:repeat(auto-fill, minmax(170px, 1fr)); gap:12px; }
  .sp-card { background:var(--panel); border:1px solid var(--line); border-radius:14px; padding:14px 16px; }
  .sp-card .ic { font-size:18px; }
  .sp-card .v { font-size:24px; font-weight:650; margin-top:4px; letter-spacing:-.01em; }
  .sp-card .l { color:var(--dim); font-size:12.5px; }
  .sp-card .dl { display:block; font-size:11.5px; color:var(--dim); margin-top:6px; }
  .sp-card.good { box-shadow: inset 0 3px 0 var(--accent2); }
  .sp-card.warn { box-shadow: inset 0 3px 0 var(--warn); }
  .sp-cols { display:flex; gap:4px; align-items:stretch; height:190px; margin-top:12px; }
  .sp-cols .col { flex:1; display:flex; flex-direction:column; justify-content:flex-end; cursor:pointer; min-width:0; }
  .sp-cols .col.future { cursor:default; opacity:.35; }
  .sp-cols .col:hover .stack { filter:brightness(1.15); }
  .sp-cols .stack { display:flex; flex-direction:column-reverse; gap:2px; min-height:2px; }
  .sp-cols .stack span { display:block; border-radius:2px; min-height:2px; }
  .sp-cols .stack span:last-child { border-radius:4px 4px 2px 2px; }
  .sp-cols .lab { font-size:10.5px; color:var(--dim); text-align:center; margin-top:5px; white-space:nowrap; overflow:hidden; height:14px; }
  .sp-trow { display:grid; grid-template-columns: minmax(0,1.3fr) 1fr auto; gap:10px; align-items:center; padding:5px 0; font-size:13px; }
  .sp-trow .nm { white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }
  .sp-trow .tr { height:8px; background:var(--panel2); border-radius:4px; overflow:hidden; }
  .sp-trow .tr span { display:block; height:100%; border-radius:4px; }
  .sp-trow .tv { white-space:nowrap; } .sp-trow .tv span { color:var(--dim); font-size:12px; }
  .sp-hours { display:flex; gap:2px; align-items:flex-end; height:70px; }
  .sp-hours span { flex:1; background:#338ced; border-radius:3px 3px 1px 1px; }
  .sp-hlabels { display:flex; font-size:10.5px; color:var(--dim); margin-top:4px; } .sp-hlabels span { flex:6; }
  .sp-facts { list-style:none; display:grid; gap:8px; font-size:13.5px; }
  .sp-facts li { display:flex; gap:10px; }
  .st-ai { margin-top:16px; border-color: rgba(152,135,239,.45); }
  .ai-ask { display:flex; justify-content:space-between; align-items:center; gap:12px; }
  .ai-h { font-size:17px; margin:8px 0 10px; }
  .ai-next { margin-top:10px; font-size:13.5px; padding-top:10px; border-top:1px solid var(--line); }
  .dy-ctx { white-space:pre-wrap; font-size:12px; line-height:1.5; max-height:420px; overflow:auto; background:var(--bg); border:1px solid var(--border); border-radius:8px; padding:10px; }
  .dy-hour { font-size:11.5px; color:var(--muted); text-transform:uppercase; letter-spacing:.04em; margin:14px 0 6px; }
  .dy-card { border:1px solid var(--border); border-radius:10px; padding:10px 12px; margin-bottom:6px; }
  .dy-top { display:flex; justify-content:space-between; gap:8px; }
  .dy-sum { margin:4px 0; font-size:13.5px; line-height:1.45; }
  #br-days a { color:var(--text); text-decoration:underline; }
  .br-bar { display:flex; align-items:center; gap:8px; flex-wrap:wrap; margin-bottom:10px; }
  .br-bar select { width:auto; padding:6px 10px; font-size:12.5px; }
  .br-chips { display:flex; gap:6px; flex-wrap:wrap; margin-bottom:10px; }
  .mt-tabs { display:flex; align-items:center; gap:6px; margin-bottom:8px; }
  .mt-tabs button { background:transparent; border:1px solid var(--line); color:var(--dim); border-radius:999px; padding:5px 12px; font-size:12.5px; cursor:pointer; }
  .mt-tabs button.active { background:var(--panel2); color:var(--text); border-color:var(--accent); }
  .mt-row { padding:10px 2px; border-bottom:1px solid var(--line); }
  .mt-row:last-child { border-bottom:0; }
  .mt-top { display:flex; gap:10px; justify-content:space-between; align-items:baseline; font-size:13.5px; }
  .mt-text { margin-top:4px; font-size:13.5px; line-height:1.55; color:var(--text); opacity:.9; white-space:pre-line; }
  .mt-note { display:flex; gap:10px; align-items:flex-start; }
  .mt-note .mt-text { margin-top:0; flex:1; }
  .mt-note .hint { white-space:nowrap; }
  .mt-ic { width:20px; text-align:center; }
  .ask-err { color:#ffb86b; }
  .pt-card { background:var(--panel2); border:1px solid var(--line); border-radius:14px; padding:4px 16px 10px; margin:12px 0; }
  .pt-card h3 { font-size:13.5px; margin:10px 0 2px; letter-spacing:.2px; }
  .pt-card .toggle-row { padding:8px 0; }
  .pt-card .toggle-row .hint { font-size:12px; margin-top:1px; }
  .pt-grid { display:grid; grid-template-columns:repeat(auto-fill, minmax(220px, 1fr)); gap:8px; margin:8px 0 10px; }
  .pt-tile { background:var(--panel); border:1px solid var(--line); border-radius:12px; padding:10px 12px; display:flex; flex-direction:column; gap:3px; min-height:62px; }
  .pt-tile.off { opacity:.55; }
  .pt-tile-top { display:flex; align-items:center; justify-content:space-between; gap:8px; font-size:13px; }
  .pt-tile .hint { font-size:11.5px; }
  .pt-tile-ctl { display:flex; gap:5px; flex-wrap:wrap; align-items:center; margin-top:5px; }
  .pt-tile-ctl select { width:auto; padding:3px 6px; font-size:11.5px; }
  .pt-tile-ctl .btn.small { padding:3px 9px; font-size:11.5px; }
  .pt-ctl { display:flex; gap:6px; align-items:center; flex-wrap:wrap; margin:-2px 0 6px; }
  .pt-ctl select { width:auto; padding:4px 8px; font-size:12px; }
  .pt-head { display:flex; gap:6px; align-items:center; flex-wrap:wrap; margin-bottom:8px; }
  .pt-pill { font-size:12px; padding:4px 10px; border-radius:999px; background:var(--panel2); border:1px solid var(--line); }
  #pet-root a, #ins-root a, #asked-root a, .ins-item a { color:var(--text); text-decoration:underline; text-decoration-color:rgba(255,255,255,.35); text-underline-offset:2px; }
  #pet-root a:hover, #ins-root a:hover, #asked-root a:hover { color:var(--accent2); }
  .ask-greet { font-weight:700; margin:2px 0 4px; }
  .ask-srcs { border-top:1px solid var(--line); margin-top:8px; }
  .ask-src { font-size:13px; margin:3px 0; }
  .ins-week { font-size:13px; font-weight:700; margin:18px 0 2px; color:var(--text); border-bottom:1px solid var(--line); padding-bottom:4px; }
  .ins-card { background:var(--panel2); border:1px solid var(--line); border-radius:12px; padding:10px 14px; margin:6px 0; font-size:13.5px; }
  .ins-top { display:flex; gap:8px; align-items:center; flex-wrap:wrap; margin-bottom:4px; }
  .ins-text { margin:2px 0 4px; line-height:1.45; }
  .ins-item { margin:2px 0 0 4px; font-size:13px; }
  .ins-due { border-color:#7c6cff66; background:rgba(124,108,255,.07); }
  .ins-recap { border-color:#ffd27a55; background:rgba(255,200,90,.06); }
  .ins-insight { border-color:#4fd1a555; }
  .ins-track { border-color:#ffb86b55; }
  .set-sub { display:inline-flex; gap:2px; padding:3px; background:var(--panel); border:1px solid var(--line); border-radius:12px; margin-bottom:14px; }
  .set-sub button { background:transparent; border:0; color:var(--dim); padding:7px 16px; border-radius:9px; cursor:pointer; font:inherit; font-weight:600; font-size:13.5px; }
  .set-sub button.active { background:rgba(255,200,90,.13); color:#ffd27a; }
  .pt-seg { grid-template-columns:repeat(4, 1fr) !important; }
  .pt-today { display:grid; grid-template-columns:1fr 1fr; gap:18px; background:var(--panel2); border:1px solid var(--line); border-radius:12px; padding:12px 14px; }
  .pt-bar { display:grid; grid-template-columns:minmax(0,1.3fr) 1fr auto; gap:8px; align-items:center; font-size:12.5px; margin:4px 0; }
  .pt-bar span { overflow:hidden; text-overflow:ellipsis; white-space:nowrap; }
  .pt-bar i { display:block; height:6px; border-radius:3px; background:var(--accent2); }
  .pt-bar b { font-weight:600; font-variant-numeric:tabular-nums; }
  .pt-dl { display:flex; gap:8px; align-items:center; flex-wrap:wrap; font-size:12.5px; margin:4px 0; }
  .pt-insight { margin:10px 0 0; font-size:13px; }
  .pt-seg { display:grid; grid-template-columns:repeat(3, 1fr); gap:8px; }
  .pt-seg button { background:var(--panel2); border:1px solid var(--line); color:var(--text); border-radius:10px; padding:10px 12px; cursor:pointer; font:inherit; text-align:left; }
  .pt-seg button small { display:block; color:var(--dim); font-size:12px; margin-top:2px; }
  .pt-seg button[aria-pressed=true] { border-color:var(--accent2); background:rgba(79,209,165,.10); }
  .pt-item, .pt-msg { display:flex; gap:6px; align-items:center; flex-wrap:wrap; padding:8px 0; border-bottom:1px solid var(--line); }
  .pt-msg { display:block; }
  .pt-mem { display:flex; gap:10px; justify-content:space-between; align-items:flex-start; padding:8px 0; border-bottom:1px solid var(--line); font-size:13px; }
  .pt-days { display:grid; grid-template-columns:repeat(7, 36px); gap:4px; margin:8px 0; }
  .pt-day, .pt-chip { background:var(--panel2); border:1px solid var(--line); color:var(--dim); border-radius:8px; padding:5px 0; cursor:pointer; font:inherit; font-size:12.5px; }
  .pt-chip { border-radius:999px; padding:4px 12px; }
  .pt-day[aria-pressed=true], .pt-chip.active { background:var(--accent); color:#fff; border-color:transparent; }
  .pt-day-h { font-size:11px; text-transform:uppercase; letter-spacing:.08em; color:var(--dim); margin:14px 0 4px; }
  .pt-log { padding:7px 0; border-bottom:1px solid var(--line); }
  .pt-log-top { display:flex; gap:8px; align-items:center; flex-wrap:wrap; font-size:13px; }
  .pt-log-sub { margin:3px 0 0 26px; font-size:12.5px; }
  .pt-tag { font-size:11px; padding:1px 7px; border-radius:999px; background:var(--panel2); color:var(--dim); border:1px solid var(--line); }
  .pt-important { color:#ffb86b; border-color:#ffb86b55; } .pt-normal { color:var(--accent2); border-color:#4fd1a555; }
  .pt-pre { white-space:pre-wrap; background:var(--panel2); border:1px solid var(--line); border-radius:8px; padding:8px 10px; font-size:11.5px; max-height:300px; overflow:auto; margin:6px 0; }
  #sec-pet input[type=time], #sec-pet input[type=number] { width:auto; }
  .rm-how { margin:8px 0 12px; font-size:13px; }
  .rm-how summary { cursor:pointer; color:var(--accent); }
  .rm-how ol { margin:8px 0 0 18px; display:grid; gap:6px; color:var(--dim); }
  .rm-how b { color:var(--text); }
  .rm-grid { display:grid; grid-template-columns:1fr 1fr; gap:8px; }
  .rm-chk { display:flex; gap:10px; align-items:flex-start; background:var(--panel2); border:1px solid var(--line); border-radius:10px; padding:10px 12px; cursor:pointer; }
  .rm-chk > span { display:flex; flex-direction:column; gap:2px; }
  .rm-chk.inline { background:none; border:0; padding:0; align-items:center; }
  .rm-chk input { margin-top:3px; }
  .rm-row { align-items:center; gap:8px; margin-top:10px; flex-wrap:wrap; }
  .rm-row select { max-width:180px; }
  #rm-ignore { width:100%; font-family:ui-monospace, Menlo, monospace; font-size:12.5px; }
  .ai-grid { display:grid; grid-template-columns: 1.3fr 1fr 1fr; gap:10px; margin-top:10px; }
  .ai-grid label { display:flex; flex-direction:column; gap:4px; font-size:12.5px; color:var(--dim); }
  .st-head h2 { font-size:22px; line-height:1.3; margin-bottom:6px; }
  .st-head p { color:var(--dim); font-size:14.5px; }
  .st-bar { display:flex; gap:2px; height:14px; margin:14px 0 8px; }
  .st-bar span { display:block; height:100%; border-radius:4px; min-width:3px; }
  .st-legend { display:flex; flex-wrap:wrap; gap:6px 16px; font-size:12.5px; color:var(--text); }
  .st-legend i { display:inline-block; width:10px; height:10px; border-radius:3px; margin-right:6px; vertical-align:-1px; }
  .st-legend b { color:var(--dim); font-weight:500; margin-left:4px; }
  .st-strip { display:flex; gap:2px; height:26px; margin-top:6px; }
  .st-strip span { flex:1; border-radius:3px; background:var(--panel2); }
  .st-hours { display:flex; font-size:11px; color:var(--dim); margin-top:4px; }
  .st-hours span { flex:6; }
  .st-table { width:100%; border-collapse:collapse; font-size:13.5px; }
  .st-table th { text-align:left; color:var(--dim); font-weight:500; font-size:12px; padding:6px 8px; border-bottom:1px solid var(--line); }
  .st-table td { padding:9px 8px; border-bottom:1px solid var(--line); vertical-align:top; }
  .st-table td.num { white-space:nowrap; color:var(--text); }
  .st-table .what { font-weight:500; }
  .st-table .sub { color:var(--dim); font-size:12px; }
  .st-kind { display:inline-block; font-size:11.5px; padding:1px 8px; border-radius:999px; border:1px solid var(--line); color:var(--text); white-space:nowrap; }
  .st-kind i { display:inline-block; width:8px; height:8px; border-radius:2px; margin-right:5px; }
  .st-ins { list-style:none; display:grid; gap:8px; }
  .st-ins li { display:flex; gap:10px; padding:10px 12px; border-radius:10px; background:var(--panel2); line-height:1.45; }
  .st-ins li.warn { box-shadow: inset 3px 0 0 var(--warn); }
  .st-ins li.good { box-shadow: inset 3px 0 0 var(--accent2); }
  .st-tip { font-size:15px; }
  .st-tip b { color:var(--accent2); }
  .st-grid { display:grid; grid-template-columns: 1.4fr 1fr; gap:16px; margin-top:16px; }
  @media (max-width: 900px) { .st-grid { grid-template-columns: 1fr; } }
  select { background: var(--panel2); border: 1px solid var(--line); color: var(--text); border-radius: 10px; padding: 10px 14px; font: inherit; font-weight: 600; cursor: pointer; }
  select:focus { outline: none; border-color: var(--accent); }
  .chartbox { width: 100%; overflow-x: auto; }
  .chartbox svg { display: block; min-width: 320px; }
  .chartlegend { display: flex; gap: 18px; margin-bottom: 10px; font-size: 12px; color: var(--dim); }
  .chartlegend i.sw { display: inline-block; width: 11px; height: 11px; border-radius: 3px; margin-right: 6px; vertical-align: -1px; }
  .cols2 { display: grid; grid-template-columns: 1fr 1fr; gap: 18px; margin-bottom: 18px; }
  .cols2 .section { margin-bottom: 0; }
  .donut-wrap { display: flex; align-items: center; gap: 22px; flex-wrap: wrap; justify-content: center; }
  .legend { display: flex; flex-direction: column; gap: 8px; }
  .legend .li { display: flex; align-items: center; gap: 8px; font-size: 13px; }
  .legend .sw { width: 12px; height: 12px; border-radius: 3px; }
  .legend .lt { color: var(--dim); font-variant-numeric: tabular-nums; margin-left: auto; padding-left: 12px; }
  .rule-form { display: grid; grid-template-columns: 1fr 1fr 1fr auto; gap: 12px; align-items: end; }
  .rule-form label { display: block; font-size: 11px; font-weight: 700; text-transform: uppercase; letter-spacing: .5px; color: var(--dim); margin-bottom: 5px; }
  table.rules { width: 100%; border-collapse: collapse; }
  table.rules th { text-align: left; font-size: 11px; text-transform: uppercase; letter-spacing: .5px; color: var(--dim); padding: 10px 8px; border-bottom: 1px solid var(--line); }
  table.rules td { padding: 12px 8px; border-bottom: 1px solid var(--line); }
  table.rules tr:last-child td { border-bottom: none; }
  table.rules .any { color: var(--dim); }
  .chip { display: inline-block; font-size: 11px; font-weight: 700; padding: 4px 10px; border-radius: 20px; background: var(--panel2); color: #cdb9ff; }
  .catpick { display: inline-flex; gap: 4px; flex-shrink: 0; white-space: nowrap; }
  .catpick button { background: var(--panel2); border: 1px solid var(--line); color: var(--dim); font-size: 11px; padding: 2px 8px; border-radius: 12px; cursor: pointer; }
  .catpick button:hover { color: var(--text); border-color: var(--accent); }
  .catpick button.on { background: var(--accent); color: #fff; border-color: var(--accent); }
  .del { color: var(--danger); background: none; border: none; cursor: pointer; font: inherit; font-weight: 600; }
  .seg { display: inline-flex; background: var(--panel2); border: 1px solid var(--line); border-radius: 10px; padding: 3px; gap: 2px; }
  .seg button { background: none; border: none; color: var(--dim); font: inherit; font-weight: 600; padding: 6px 14px; border-radius: 8px; cursor: pointer; }
  .seg button.on { background: var(--accent); color: #fff; }
  .callegend { display: flex; gap: 14px; flex-wrap: wrap; font-size: 11px; color: var(--dim); margin-bottom: 12px; }
  .callegend i { display: inline-block; width: 9px; height: 9px; border-radius: 50%; margin-right: 5px; }
  .cal-head { display: grid; grid-template-columns: repeat(7, 1fr); gap: 6px; margin-bottom: 6px; }
  .cal-head div { text-align: center; font-size: 11px; color: var(--dim); text-transform: uppercase; }
  .cal-grid { display: grid; grid-template-columns: repeat(7, 1fr); gap: 6px; }
  .cal-cell { background: var(--panel2); border: 1px solid var(--line); border-radius: 10px; min-height: 74px; padding: 6px 8px; cursor: pointer; }
  .cal-cell:hover { border-color: var(--accent); }
  .cal-cell.blank { background: none; border: none; cursor: default; }
  .cal-cell.today { border-color: var(--accent2); }
  .cal-cell.sel { border-color: var(--accent); box-shadow: 0 0 0 1px var(--accent); }
  .cal-cell .dn, .wk-col .dn { font-size: 12px; font-weight: 700; color: var(--dim); margin-bottom: 5px; }
  .cal-cell.today .dn, .wk-col.today .dn { color: var(--accent2); }
  .cal-dots { display: flex; flex-wrap: wrap; gap: 3px; }
  .cal-dots i { width: 8px; height: 8px; border-radius: 50%; display: inline-block; }
  .cal-more { font-size: 10px; color: var(--dim); margin-top: 3px; }
  .wk-grid { display: grid; grid-template-columns: repeat(7, 1fr); gap: 8px; }
  .wk-col { background: var(--panel2); border: 1px solid var(--line); border-radius: 10px; padding: 8px; min-height: 130px; cursor: pointer; overflow: hidden; }
  .wk-col:hover { border-color: var(--accent); }
  .wk-col.today { border-color: var(--accent2); }
  .wk-col.sel { border-color: var(--accent); box-shadow: 0 0 0 1px var(--accent); }
  .hchip { display: flex; align-items: center; gap: 5px; font-size: 11px; margin-bottom: 5px; color: #c6cad6; }
  .hchip i { flex: none; width: 8px; height: 8px; border-radius: 50%; }
  .hchip span { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .mini3 { display: grid; grid-template-columns: repeat(3, 1fr); gap: 16px; }
  .mini-cal .mc-title { text-align: center; font-weight: 700; font-size: 13px; margin-bottom: 8px; }
  .mini-cal .cal-head { gap: 2px; margin-bottom: 2px; }
  .mini-grid { display: grid; grid-template-columns: repeat(7, 1fr); gap: 2px; }
  .mini-cell { aspect-ratio: 1; border-radius: 5px; background: var(--panel2); cursor: pointer; font-size: 10px; color: var(--dim); display: flex; align-items: center; justify-content: center; }
  .mini-cell:hover { outline: 1px solid var(--accent); }
  .mini-cell.blank { background: none; cursor: default; }
  .mini-cell.blank:hover { outline: none; }
  .mini-cell.today { outline: 1px solid var(--accent2); color: var(--accent2); font-weight: 700; }
  details.drop > summary { cursor: pointer; list-style: none; color: var(--dim); font-size: 12px; font-weight: 600; padding: 8px 12px; background: var(--panel2); border: 1px solid var(--line); border-radius: 10px; user-select: none; }
  details.drop > summary:hover { color: var(--text); border-color: var(--accent); }
  details.drop > summary::-webkit-details-marker { display: none; }
  details.drop > summary::before { content: '\25B8  '; }
  details.drop[open] > summary::before { content: '\25BE  '; }
  details.drop > .dropbody { padding: 2px 4px 0; }
  a.tlink { color: inherit; text-decoration: underline dotted; text-underline-offset: 3px; }
  a.tlink:hover { color: var(--accent); }
  @media (max-width: 760px) { .cols2 { grid-template-columns: 1fr; } .rule-form { grid-template-columns: 1fr 1fr; } .mini3 { grid-template-columns: 1fr; } .wk-grid { grid-template-columns: repeat(2, 1fr); } }
  @media (max-width: 640px) { .bar-row .name { width: 110px; } .cal-cell { min-height: 52px; padding: 4px 5px; } }
  /* Testing */
  .ts-cards { display: grid; grid-template-columns: repeat(3, 1fr); gap: 10px; margin: 12px 0; }
  .ts-cards .card { padding: 12px 14px; }
  .ts-actions { flex-wrap: wrap; gap: 8px; margin: 4px 0 6px; }
  .ts-actions label { display: flex; align-items: center; gap: 6px; color: var(--dim); font-size: 13px; margin-right: 6px; }
  .ts-on { display: flex; align-items: center; gap: 6px; font-weight: 600; cursor: pointer; }
  .ts-on input { width: auto; }
  .ts-row { border: 1px solid var(--line); border-radius: 12px; padding: 10px 12px; margin-bottom: 8px; background: var(--panel2); }
  .ts-row.down { border-left: 3px solid var(--danger); }
  .ts-row.up { border-left: 3px solid var(--accent2); }
  .ts-top { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }
  .ts-kind { font-size: 12px; font-weight: 600; background: var(--panel); border: 1px solid var(--line); border-radius: 999px; padding: 1px 9px; }
  .ts-said { margin: 6px 0 3px; font-weight: 600; }
  .ts-th { background: var(--panel); border: 1px solid var(--line); border-radius: 999px; padding: 2px 10px; cursor: pointer; font-size: 14px; opacity: .65; }
  .ts-th:hover { opacity: 1; }
  .ts-th.on { opacity: 1; border-color: var(--accent); background: rgba(124,108,255,.22); }
  .ts-why { display: flex; flex-wrap: wrap; gap: 6px; align-items: center; margin-top: 8px; }
  .ts-chip { background: var(--panel); border: 1px solid var(--line); color: var(--text); border-radius: 999px; padding: 3px 11px; font: inherit; font-size: 12.5px; cursor: pointer; }
  .ts-chip.on { background: rgba(79,209,165,.2); border-color: var(--accent2); }
  input[type=text].ts-note { flex: 1 1 220px; width: auto; padding: 6px 10px; font-size: 13px; }
  .ts-x { background: none; border: none; color: var(--dim); cursor: pointer; font-size: 13px; }
  .ts-det summary { cursor: pointer; color: var(--dim); font-size: 12px; margin-top: 6px; }
  .ts-filters { display: flex; gap: 6px; flex-wrap: wrap; align-items: center; }
  .fl-lane { margin-bottom: 18px; }
  .fl-title { font-size: 12px; color: var(--dim); text-transform: uppercase; letter-spacing: .6px; margin-bottom: 8px; }
  .fl-row { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }
  .fl-row > i { color: var(--dim); font-style: normal; font-size: 16px; }
  .fl-box { background: var(--panel2); border: 1px solid var(--line); border-radius: 10px; padding: 8px 11px; flex: 0 1 165px; min-width: 120px; }
  .fl-box b { display: block; font-size: 13px; margin-bottom: 2px; }
  .fl-box span { display: block; color: var(--dim); font-size: 12px; line-height: 1.35; }
  .fl-box.ai { border-color: rgba(124,108,255,.65); }
  .fl-box.check { border-color: rgba(255,180,84,.7); }
  .fl-box.ok { border-color: rgba(79,209,165,.7); }
  .fl-split { display: flex; flex-direction: column; gap: 6px; }
  .fl-legend { display: flex; gap: 14px; flex-wrap: wrap; font-size: 12px; color: var(--dim); margin-bottom: 14px; }
  .fl-legend i { display: inline-block; width: 12px; height: 12px; border-radius: 3px; border: 2px solid; vertical-align: -2px; margin-right: 5px; }
</style>
</head>
<body>
<header>
  <h1>🦜 Mitthu<span>AI</span></h1>
  <nav>
    <button id="tab-today" class="active" onclick="show('today')">Today</button>
    <button id="tab-story" onclick="show('story')">Story</button>
    <button id="tab-trends" onclick="show('trends')">Trends</button>
    <button id="tab-search" onclick="show('search')">Search</button>
    <button id="tab-brain" onclick="show('brain')">Brain</button>
    <button id="tab-history" onclick="show('history')">History</button>
    <button id="tab-rules" onclick="show('rules')">Rules</button>
    <button id="tab-settings" onclick="show('settings')">Settings</button>
    <button id="tab-testing" class="hidden" onclick="show('testing')">🧪 Testing</button>
  </nav>
  <div id="statusdot"><div class="dot" id="dot"></div><span id="statustext">tracking</span></div>
</header>
<main>

<div id="view-today">
  <div class="row" style="margin-bottom:16px">
    <input type="date" id="daypick" style="max-width:180px" onchange="loadToday()">
    <button class="btn ghost" onclick="shiftDay(-1)">&larr;</button>
    <button class="btn ghost" onclick="shiftDay(1)">&rarr;</button>
    <button class="btn ghost" onclick="loadDigest()">Daily review</button>
  </div>
  <div class="grid">
    <div class="card"><div class="k">Active screen time</div><div class="v" id="stat-active">–</div><div class="hint">Focused active screen time.</div></div>
    <div class="card"><div class="k">Away (idle)</div><div class="v" id="stat-idle">–</div><div class="hint">Time spent away from keyboard.</div></div>
    <div class="card"><div class="k">Focus vs multitasking</div><div class="v" id="stat-focus" style="color:var(--accent2)">–</div><div class="hint" id="stat-focus-sub">&nbsp;</div></div>
    <div class="card"><div class="k">Tracked events</div><div class="v" id="stat-events" style="color:var(--accent)">–</div><div class="hint">Activity switches logged today.</div></div>
  </div>
  <div class="section hidden" id="digest-box"><h2>Daily review</h2><pre class="digest" id="digest-text"></pre></div>
  <div class="cols2">
    <div class="section"><h2>Category distribution</h2>
      <div class="donut-wrap"><svg id="donut" viewBox="0 0 200 200" width="200" height="200"></svg>
        <div id="donut-legend" class="legend"></div>
      </div>
    </div>
    <div class="section"><h2>Top applications</h2><div id="top-apps"><div class="empty">no data yet</div></div></div>
  </div>
  <div class="section">
    <div class="sechead"><h2>Timeline</h2><button class="btn small ghost" id="sortbtn" onclick="toggleSort()">Newest first ↓</button></div>
    <p class="hint" style="margin-bottom:8px">Tap a category chip on any row to teach MitthuAI. <b>That row</b> moves in full — every tab in it, and any stretch played fullscreen — so the donut and focus score above agree with what you just said, and identical activity within ±10 min follows it. Other days keep their own labels; tap them if you want them changed. The title also becomes a rule, so the same page is tagged on sight from now on.</p>
    <div id="timeline"><div class="empty">no activity logged for this day</div></div>
  </div>
  <div class="section" id="asks-sec">
    <div class="mt-tabs"><h2 style="margin:0">🦜 Mitthu</h2><span style="flex:1"></span>
      <button id="mt-tab-asks" class="active" onclick="mtTab('asks')">💬 Asked</button>
      <button id="mt-tab-notes" onclick="mtTab('notes')">🔔 Notifications</button></div>
    <div id="asks-box"></div>
    <div id="notes-box" class="hidden"></div>
  </div>
</div>

<div id="view-story" class="hidden">
  <div class="st-nav">
    <div class="seg" role="tablist">
      <button id="st-m-day" class="on" onclick="stSetMode('day')">Day</button>
      <button id="st-m-week" onclick="stSetMode('week')">Week</button>
      <button id="st-m-month" onclick="stSetMode('month')">Month</button>
    </div>
    <button class="btn ghost" title="Previous (←)" onclick="stShift(-1)">&larr;</button>
    <div class="day" id="st-day">–</div>
    <button class="btn ghost" title="Next (→)" id="st-next" onclick="stShift(1)">&rarr;</button>
    <input type="date" id="st-pick" style="max-width:170px" onchange="stJump(this.value)">
    <button class="btn ghost small" onclick="stJump(todayStr())">Today</button>
    <span class="hint" style="margin-left:auto">Swipe or ← → to move</span>
  </div>
  <div class="wrap" id="st-wrap">
    <!-- Day -->
    <div id="st-dayview">
      <div class="card st-head">
        <h2 id="st-headline">–</h2>
        <p id="st-summary"></p>
        <div class="st-bar" id="st-bar" role="img" aria-label="Time by kind of activity"></div>
        <div class="st-legend" id="st-legend"></div>
      </div>
      <div class="card st-ai hidden" id="st-ai-day"></div>
      <div class="card" style="margin-top:16px">
        <div class="k" style="margin-bottom:4px">Your day, ten minutes at a time</div>
        <div class="st-strip" id="st-strip"></div>
        <div class="st-hours" id="st-hours"></div>
      </div>
      <div class="st-grid">
        <div class="card">
          <div class="k" style="margin-bottom:8px">What you did</div>
          <table class="st-table">
            <thead><tr><th>What</th><th>Kind</th><th>Time</th><th>When</th></tr></thead>
            <tbody id="st-acts"></tbody>
          </table>
          <button class="btn ghost small" id="st-more" style="margin-top:10px" onclick="storyAll=!storyAll;renderStory()">Show more</button>
        </div>
        <div>
          <div class="card">
            <div class="k" style="margin-bottom:8px">What it says about your day</div>
            <ul class="st-ins" id="st-ins"></ul>
          </div>
          <div class="card st-tip" style="margin-top:16px"><b>Try tomorrow:</b> <span id="st-tip"></span></div>
        </div>
      </div>
    </div>
    <!-- Week / Month -->
    <div id="st-periodview" class="hidden">
      <div class="st-cards" id="sp-cards"></div>
      <div class="card st-ai hidden" id="st-ai-period"></div>
      <div class="card" style="margin-top:16px">
        <div class="row" style="justify-content:space-between;align-items:baseline">
          <div class="k">Each day, by kind</div><span class="hint">Click a day to open its story</span>
        </div>
        <div class="sp-cols" id="sp-cols" role="img" aria-label="Time per day by kind of activity"></div>
        <div class="st-legend" id="sp-legend" style="margin-top:10px"></div>
      </div>
      <div class="st-grid">
        <div class="card">
          <div class="k" style="margin-bottom:10px">Where the time went</div>
          <div id="sp-top"></div>
        </div>
        <div>
          <div class="card">
            <div class="k" style="margin-bottom:8px">When you study</div>
            <div class="sp-hours" id="sp-hours" role="img" aria-label="Study minutes by hour of day"></div>
            <div class="sp-hlabels"><span>12 AM</span><span>6 AM</span><span>12 PM</span><span>6 PM</span><span></span></div>
          </div>
          <div class="card" style="margin-top:16px">
            <div class="k" style="margin-bottom:8px">Worth knowing</div>
            <ul class="sp-facts" id="sp-facts"></ul>
          </div>
        </div>
      </div>
    </div>
  </div>
</div>

<div id="view-trends" class="hidden">
  <div class="row" style="margin-bottom:16px">
    <select id="range" onchange="loadTrends()">
      <option value="7">This week</option>
      <option value="30">This month</option>
      <option value="90">Last 3 months</option>
    </select>
  </div>
  <div class="grid">
    <div class="card"><div class="k" id="t-active-k">Active time</div><div class="v" id="t-active">–</div><div class="hint" id="t-active-d">&nbsp;</div></div>
    <div class="card"><div class="k" id="t-focus-k">Focus score</div><div class="v" id="t-focus" style="color:var(--accent2)">–</div><div class="hint" id="t-focus-d">&nbsp;</div></div>
    <div class="card"><div class="k" id="t-idle-k">Idle time</div><div class="v" id="t-idle">–</div><div class="hint" id="t-idle-d">&nbsp;</div></div>
  </div>
  <div class="cols2">
    <div class="section"><h2>Focus vs multitasking trend</h2><div id="chart-line" class="chartbox"><div class="empty">no data</div></div></div>
    <div class="section"><h2>Daily activity pattern</h2>
      <div class="chartlegend"><span><i class="sw" style="background:#5b8def"></i>Active (min)</span><span><i class="sw" style="background:#4a4f5e"></i>Away (min)</span></div>
      <div id="chart-bars" class="chartbox"><div class="empty">no data</div></div>
    </div>
  </div>
  <div class="section"><h2>Category summary</h2>
    <div class="donut-wrap"><svg id="donut2" viewBox="0 0 200 200" width="200" height="200"></svg>
      <div id="donut-legend2" class="legend"></div>
    </div>
  </div>
</div>

<div id="view-search" class="hidden">
  <div class="section">
    <div class="row">
      <input type="text" id="q" placeholder="Search your memory — e.g. 'that video about transformers', 'electricity bill'…" onkeydown="if(event.key==='Enter')doSearch()">
      <button class="btn" onclick="doSearch()">Search</button>
    </div>
    <div class="row" style="margin-top:10px">
      <label class="hint">From <input type="date" id="q-from" style="width:auto"></label>
      <label class="hint">To <input type="date" id="q-to" style="width:auto"></label>
      <span class="hint" id="q-mode"></span>
    </div>
  </div>
  <div class="section"><h2>Results</h2><div id="results"><div class="empty">search across everything you've seen on this Mac</div></div></div>
</div>

<div id="view-brain" class="hidden">
  <div class="mt-tabs" style="margin-bottom:12px"><button class="mt-tab on" id="brt-items" onclick="brTab('items')">🧠 Items</button><button class="mt-tab" id="brt-days" onclick="brTab('days')">📅 Days</button></div>
  <div id="br-days" style="display:none">
    <div class="section">
      <div class="br-bar"><h2 style="margin:0" id="dy-title">Today</h2><span class="hint" id="dy-until"></span><span style="flex:1"></span>
        <select id="dy-pick" onchange="loadDays(this.value)"></select></div>
      <div id="dy-list"><div class="empty">Loading…</div></div>
    </div>
    <div class="section">
      <div class="mt-tabs"><button class="mt-tab on" data-f="context" onclick="dyFile('context')">📄 Context</button><button class="mt-tab" data-f="week" onclick="dyFile('week')">🗓 This week</button><button class="mt-tab" data-f="month" onclick="dyFile('month')">📆 This month</button></div>
      <div class="hint" id="dy-path" style="margin:8px 0"></div><pre id="dy-ctx" class="dy-ctx"></pre></div>
  </div>
  <div id="br-items">
  <div class="section">
    <h2>Add item</h2>
    <div class="row">
      <input type="text" id="new-title" placeholder="e.g. Pay electricity bill">
      <input type="text" id="new-note" placeholder="note (optional) — what this actually is" style="max-width:280px">
      <input type="date" id="new-due" style="max-width:180px">
      <input type="time" id="new-time" lang="en-US" style="max-width:150px" title="Reminder time (default 9:00 AM)">
      <button class="btn" onclick="createFact()">Add</button>
    </div>
    <p class="hint" style="margin-top:6px">Pick a date and (optionally) a time — you'll get the reminder at that exact time; without a time it defaults to 9:00 AM.</p>
  </div>
  <div class="section"><h2>⏰ Upcoming reminders</h2><div id="reminders"><div class="empty">no reminders scheduled</div></div></div>
  <div class="section">
    <div class="br-bar"><h2 style="margin:0">Open items <span class="hint" id="br-count"></span></h2><span style="flex:1"></span>
      <select id="br-sort" onchange="brSort=this.value;renderBrain()">
        <option value="smart">✨ Smart: overdue, soon, then the rest</option>
        <option value="due">⏰ Due date</option>
        <option value="new">🆕 Newest first</option>
        <option value="old">🗂 Oldest first</option>
        <option value="kind">🏷 By type</option>
      </select>
      <select id="br-remove" onchange="brRemove(this)">
        <option value="">🗑 Remove…</option>
        <option value="10">Top 10 shown</option>
        <option value="20">Top 20 shown</option>
        <option value="all">All shown</option>
      </select>
    </div>
    <div class="br-chips" id="br-chips"></div>
    <div id="facts"><div class="empty">nothing here yet — bills and deadlines you see on screen appear automatically</div></div>
  </div>
  </div>
</div>

<div id="view-history" class="hidden">
  <div class="row" style="margin-bottom:16px; flex-wrap:wrap">
    <div class="seg" id="hist-seg">
      <button data-m="week" class="on" onclick="setHistMode('week')">Week</button>
      <button data-m="month" onclick="setHistMode('month')">Month</button>
      <button data-m="3mo" onclick="setHistMode('3mo')">3 Months</button>
    </div>
    <button class="btn ghost" onclick="histShift(-1)">&larr;</button>
    <b id="hist-label" style="min-width:170px;text-align:center"></b>
    <button class="btn ghost" onclick="histShift(1)">&rarr;</button>
    <button class="btn ghost" onclick="histToday()">Today</button>
    <span style="flex:1"></span>
    <button class="btn ghost" onclick="exportICS()">📅 Export .ics</button>
  </div>
  <div class="grid">
    <div class="card"><div class="k">Videos watched</div><div class="v" id="h-watched" style="color:#22d3ee">–</div><div class="hint" id="h-watched-d">&nbsp;</div></div>
    <div class="card"><div class="k">Revisions done</div><div class="v" id="h-done" style="color:var(--accent2)">–</div><div class="hint" id="h-done-d">&nbsp;</div></div>
    <div class="card"><div class="k">Revisions missed</div><div class="v" id="h-missed" style="color:var(--danger)">–</div><div class="hint" id="h-missed-d">&nbsp;</div></div>
    <div class="card"><div class="k">Completion rate</div><div class="v" id="h-rate">–</div><div class="hint" id="h-rate-d">&nbsp;</div></div>
  </div>
  <div class="section">
    <div class="sechead"><h2 id="hist-cal-title">Calendar</h2></div>
    <div class="callegend">
      <span><i style="background:#22d3ee"></i>Watched</span>
      <span><i style="background:#4fd1a5"></i>Revised</span>
      <span><i style="background:#ff6b6b"></i>Missed</span>
      <span><i style="background:#ffb454"></i>Due today</span>
      <span><i style="background:#7c6cff"></i>Upcoming</span>
      <span><i style="background:#5b6274"></i>Closed early <b>(kept out of the calendar)</b></span>
    </div>
    <div id="hist-cal"><div class="empty">loading…</div></div>
    <p class="hint" style="margin-top:10px">Click any day to see exactly what happened — and mark revisions as done.</p>
    <details class="drop hidden" id="hist-closed" style="margin-top:12px">
      <summary>Closed early <span id="hist-closed-n"></span> — steps that never came round, because you finished or dismissed the item first</summary>
      <div class="dropbody" id="hist-closed-items"></div>
    </details>
  </div>
  <div class="section hidden" id="hist-day-box">
    <h2 id="hist-day-title">Day</h2>
    <div id="hist-day-items"></div>
  </div>
  <div class="section hidden" id="hist-cmp-box"><h2>Month-by-month comparison</h2><div id="hist-cmp"></div></div>
  <div class="section">
    <h2>Google Calendar sync</h2>
    <p class="hint">“Export .ics” downloads your entire upcoming revision &amp; deadline schedule as a standard calendar file. Import it at calendar.google.com → ⚙ Settings → Import &amp; export → Import (Apple Calendar and Outlook open the file directly). Individual upcoming items also have a “+ GCal” button in the day view to add just that one event. Everything stays local — nothing is sent anywhere.</p>
  </div>
</div>

<div id="view-rules" class="hidden">
  <div class="section">
    <h2>Create categorization rule</h2>
    <p class="hint" style="margin-bottom:12px">Automatically tag activity. Group related study portals and videos under the same category so they count as focus, not multitasking. Leave a field blank to match anything.</p>
    <p class="hint" style="margin-bottom:12px"><b>A rule applies from now on.</b> Days already recorded keep the labels they were given, so writing a rule today never redraws last week's numbers behind your back — and deleting a rule doesn't change past days either.</p>
    <div class="rule-form">
      <div><label>Application name</label><input type="text" id="rule-app" placeholder="e.g. Safari"></div>
      <div><label>Window title contains</label><input type="text" id="rule-title" placeholder="e.g. YouTube"></div>
      <div><label>Category / topic</label>
        <input type="text" id="rule-cat" list="cat-list" placeholder="e.g. Study">
        <datalist id="cat-list"></datalist>
      </div>
      <button class="btn" onclick="addRule()">Apply rule</button>
    </div>
    <label class="hint" style="display:flex;align-items:flex-start;gap:8px;margin-top:14px;cursor:pointer">
      <input type="checkbox" id="rule-backfill" style="width:auto;margin-top:2px">
      <span>Also apply to past activity — re-labels every day already recorded that matches this rule. Anything you tagged by hand on the timeline is left alone. <b>This can't be undone by deleting the rule.</b></span>
    </label>
    <p class="hint" id="rule-msg" style="margin-top:10px">&nbsp;</p>
  </div>
  <div class="section">
    <h2>Active categorization rules</h2>
    <div id="rules-table"><div class="empty">no rules yet</div></div>
  </div>
</div>

<div id="view-testing" class="hidden"><div id="ts-root"><p class="hint">Loading…</p></div></div>

<div id="view-settings" class="hidden">
  <div class="set-sub"><button id="set-sub-general" onclick="setPane('general')">General</button><button id="set-sub-pet" onclick="setPane('pet')">🦜 Pet</button><button id="set-sub-insights" onclick="setPane('insights')">✨ Insights</button><button id="set-sub-asked" onclick="setPane('asked')">💬 Asked</button></div>
  <div class="section">
    <h2>Capture</h2>
    <div class="toggle-row"><div><b>Pause tracking</b><div class="hint">Stops all logging until resumed.</div></div><input type="checkbox" id="set-paused" onchange="saveSettings()"></div>
    <div class="toggle-row"><div><b>Capture on-screen text</b><div class="hint">Reads visible text via macOS accessibility — powers memory search.</div></div><input type="checkbox" id="set-text" onchange="saveSettings()"></div>
    <div class="toggle-row"><div><b>Capture browser URLs</b><div class="hint">Uses Apple Events (asks permission once per browser).</div></div><input type="checkbox" id="set-urls" onchange="saveSettings()"></div>
    <div class="toggle-row"><div><b>Auto spaced-repetition for study videos</b><div class="hint">Watched lectures/tutorials get revision reminders after 1/3/7/14/30 days.</div></div><input type="checkbox" id="set-revise" onchange="saveSettings()"></div>
  </div>
  <div class="section">
    <h2>Startup</h2>
    <div class="toggle-row"><div><b>Open MitthuAI at login</b><div class="hint">macOS starts MitthuAI automatically after every login or restart, so tracking is never silently off. Appears in System Settings → General → Login Items.</div></div><input type="checkbox" id="set-login" onchange="saveSettings()"></div>
    <div class="toggle-row"><div><b>Quit MitthuAI</b><div class="hint">Stops tracking and the parrot until you open MitthuAI again. Also in the menu-bar icon and on a right-click of the parrot.</div></div><button class="btn ghost small" onclick="if(confirm('Quit MitthuAI? Tracking stops until you open it again.')) api('/api/quit',{method:'POST',body:'{}'}).then(()=>document.body.innerHTML='<p style=&quot;padding:40px&quot;>MitthuAI has quit. Open it from Applications to start again.</p>')">Quit</button></div>
  </div>
  <div class="section">
    <h2>AI (optional) — one model for everything</h2>
    <p class="hint" style="margin-bottom:10px">The one AI MitthuAI uses everywhere: the Story page’s AI read, and Mitthu’s checks, answers, titles, recaps and deadline reading (switch those on in 🦜 Pet). Pick a free local model (Ollama, LM Studio), a hosted OpenAI-compatible one (OpenAI, OpenRouter, Groq), or Claude through your subscription. A local model keeps everything on this Mac.</p>
    <div class="toggle-row"><div><b>Use AI</b></div><input type="checkbox" id="set-ai" onchange="saveAI()"></div>
    <div class="ai-grid">
      <label>AI<select id="set-ai-provider" onchange="saveAI()"><option value="api">A model server — local or hosted</option><option value="claude">Claude — my subscription (Claude Code)</option><option value="gemini">Gemini — my Google account (Antigravity CLI)</option></select></label>
      <label class="ai-claude">Claude model<select id="set-ai-claude" onchange="saveAI()"><option value="haiku">Haiku — light on usage</option><option value="sonnet">Sonnet</option><option value="opus">Opus</option></select></label>
      <label class="ai-gemini">Gemini model<select id="set-ai-gemini" onchange="saveAI()"><option value="">Default</option></select></label>
    </div>
    <div class="ai-grid ai-api">
      <label>Base URL<input type="text" id="set-ai-url" placeholder="http://localhost:11434/v1"></label>
      <label>Model<input type="text" id="set-ai-model" placeholder="e.g. llama3.2, gpt-4o-mini"></label>
      <label>API key <span class="hint">(not needed for local)</span><input type="password" id="set-ai-key" placeholder="leave blank to keep the saved one" autocomplete="off"></label>
    </div>
    <div class="row" style="margin-top:10px;flex-wrap:wrap;gap:8px">
      <button class="btn" onclick="saveAI()">Save</button>
      <span class="ai-api-btns" style="display:contents">
      <button class="btn ghost" onclick="testAI()">Test</button>
      <button class="btn ghost small" onclick="aiPreset('http://localhost:11434/v1')">Ollama</button>
      <button class="btn ghost small" onclick="aiPreset('http://localhost:1234/v1')">LM Studio</button>
      <button class="btn ghost small" onclick="aiPreset('https://api.openai.com/v1','gpt-4o-mini')">OpenAI</button>
      <button class="btn ghost small" onclick="aiPreset('https://openrouter.ai/api/v1')">OpenRouter</button>
      <button class="btn ghost small" onclick="aiPreset('https://api.groq.com/openai/v1')">Groq</button>
      <button class="btn ghost small" onclick="clearAIKey()">Forget key</button>
      </span>
    </div>
    <p class="hint" id="ai-status" style="margin-top:6px">&nbsp;</p>
  </div>
  <div class="section">
    <h2>Storage</h2>
    <div id="storage-box"><p class="hint">Loading…</p></div>
  </div>
  <div class="section">
    <h2>Search quality (embeddings)</h2>
    <p class="hint" style="margin-bottom:10px">Active model: <span id="emb-model" class="chip">–</span></p>
    <div class="toggle-row"><div><b>Turbo accuracy (bring your own OpenAI key)</b><div class="hint">Uses OpenAI text-embedding-3-small for higher-accuracy, multilingual search. Sends captured text to OpenAI — opt-in. Your key is stored in the macOS Keychain, never in the database, and you're billed by OpenAI directly.</div></div><input type="checkbox" id="set-turbo" onchange="saveSettings()"></div>
    <div class="row" style="margin-top:10px">
      <input type="text" id="set-openai" placeholder="sk-… (leave blank to keep existing; clears if emptied on save)">
      <button class="btn" onclick="saveSettings()">Save key</button>
    </div>
    <p class="hint" id="openai-status" style="margin-top:6px">&nbsp;</p>
  </div>
  <div class="section" id="sec-reminders">
    <h2>Deadlines &amp; reminders</h2>
    <p class="hint" style="margin-bottom:6px">MitthuAI reads lines on your screen that state something you have to do by a date — “Last date to apply: Sep 12”, “Assignment due Friday”, “Join the call tomorrow at 5” — files them in Brain, and nudges you before they’re due. These switches decide where it looks and when it nudges.</p>
    <details class="rm-how"><summary>How it decides, step by step</summary>
      <ol>
        <li><b>Where:</b> only the kinds of place switched on below, never MitthuAI’s own dashboard, never your ignore list, and never Finder, App Store, System Settings or Activity Monitor.</li>
        <li><b>Which lines:</b> a line with a deadline word — <i>due, deadline, last date, expires, renew, pay by, submit by, apply by, closes on, valid till, overdue, pending</i> — up to 45 words; or a spoken date (<i>tomorrow, next Friday, this week, in 3 days</i>) next to something you’d do (<i>meet, call, submit, pay, exam, class, register…</i>), up to 25 words.</li>
        <li><b>Thrown out:</b> sales and promo copy (<i>% off, shop now, limited time, newsletter…</i>), “due to …”, fragments under 3 words, and chat timestamps.</li>
        <li><b>The date:</b> the one right after the deadline word. No time given → 9 AM. A written year is trusted; a past date without a year rolls to next year; more than 2 years ahead is ignored. 12/09-style dates are marked <b>check date</b>.</li>
        <li><b>Once only:</b> one item per kind per due day per screen, nothing already in Brain, and at most the hourly limit below. A line with an amount (₹, $, Rs) is filed as a bill.</li>
        <li><b>Nudges:</b> at the times below — but never one within the “too soon” window of when you saw it, since you just read it — and never during quiet hours (those wait for the morning).</li>
      </ol>
      <p class="hint" style="margin-top:8px">Every rule, with examples: <a href="https://github.com/Amritkumarchanchal/MitthuAI/blob/main/docs/REMINDERS.md" target="_blank" rel="noopener">docs/REMINDERS.md</a>. Why each line was kept or skipped: <i>Recent detections</i>, further down.</p>
    </details>
    <div class="toggle-row"><div><b>Find deadlines on screen</b><div class="hint">Off stops new items. Brain keeps what it has, and 📅 still lets you add a date by hand.</div></div><input type="checkbox" id="rm-on" onchange="saveReminders()"></div>
    <div class="k" style="margin:14px 0 6px">Look in</div>
    <div class="rm-grid">
      <label class="rm-chk"><input type="checkbox" id="rm-mail" onchange="saveReminders()"><span><b>Mail</b><span class="hint">Mail, Outlook, Gmail in a browser… where most real deadlines come from</span></span></label>
      <label class="rm-chk"><input type="checkbox" id="rm-web" onchange="saveReminders()"><span><b>Web pages</b><span class="hint">course portals, application and bill pages</span></span></label>
      <label class="rm-chk"><input type="checkbox" id="rm-chat" onchange="saveReminders()"><span><b>Chats</b><span class="hint">Messages, WhatsApp, Telegram, Slack… mostly chatter: of 194 found, none were kept</span></span></label>
      <label class="rm-chk"><input type="checkbox" id="rm-other" onchange="saveReminders()"><span><b>Other apps</b><span class="hint">Notes, Journal, documents, code editors…</span></span></label>
    </div>
    <div class="toggle-row" style="margin-top:10px"><div><b>Also catch spoken dates</b><div class="hint">“Join us tomorrow”, “submit by next Friday”. Off = only lines with a deadline word.</div></div><input type="checkbox" id="rm-spoken" onchange="saveReminders()"></div>
    <div class="row rm-row"><label class="hint">New items at most</label>
      <select id="rm-cap" onchange="saveReminders()"><option value="2">2</option><option value="4">4</option><option value="6">6</option><option value="10">10</option><option value="20">20</option></select>
      <span class="hint">per hour</span></div>
    <div class="k" style="margin:14px 0 6px">Never look on these sites or apps <span class="hint">(one per line — a domain like <code>github.com</code> or an app like <code>Journal</code>)</span></div>
    <textarea id="rm-ignore" rows="4" onchange="saveReminders()"></textarea>

    <div class="k" style="margin:16px 0 6px">Remind me</div>
    <div class="row rm-row"><label class="rm-chk inline"><input type="checkbox" id="rm-daybefore" onchange="saveReminders()"><span><b>The day before</b></span></label>
      <label class="hint" style="margin-left:14px">On the day</label>
      <select id="rm-onday" onchange="saveReminders()"><option value="at">at the due time</option><option value="1h">1 hour before</option><option value="3h">3 hours before</option><option value="off">no reminder</option></select></div>
    <div class="row rm-row"><label class="hint">Skip a reminder that would come within</label>
      <select id="rm-lead" onchange="saveReminders()"><option value="0">0 h</option><option value="1">1 h</option><option value="2">2 h</option><option value="4">4 h</option><option value="12">12 h</option></select>
      <span class="hint">of seeing the item — you just read it</span></div>
    <div class="row rm-row"><label class="rm-chk inline"><input type="checkbox" id="rm-quiet" onchange="saveReminders()"><span><b>Quiet hours</b></span></label>
      <select id="rm-qs" onchange="saveReminders()"><option value="0">12 AM</option><option value="1">1 AM</option><option value="2">2 AM</option><option value="3">3 AM</option><option value="4">4 AM</option><option value="5">5 AM</option><option value="6">6 AM</option><option value="7">7 AM</option><option value="8">8 AM</option><option value="9">9 AM</option><option value="10">10 AM</option><option value="11">11 AM</option><option value="12">12 PM</option><option value="13">1 PM</option><option value="14">2 PM</option><option value="15">3 PM</option><option value="16">4 PM</option><option value="17">5 PM</option><option value="18">6 PM</option><option value="19">7 PM</option><option value="20">8 PM</option><option value="21">9 PM</option><option value="22">10 PM</option><option value="23">11 PM</option></select><span class="hint">to</span>
      <select id="rm-qe" onchange="saveReminders()"><option value="0">12 AM</option><option value="1">1 AM</option><option value="2">2 AM</option><option value="3">3 AM</option><option value="4">4 AM</option><option value="5">5 AM</option><option value="6">6 AM</option><option value="7">7 AM</option><option value="8">8 AM</option><option value="9">9 AM</option><option value="10">10 AM</option><option value="11">11 AM</option><option value="12">12 PM</option><option value="13">1 PM</option><option value="14">2 PM</option><option value="15">3 PM</option><option value="16">4 PM</option><option value="17">5 PM</option><option value="18">6 PM</option><option value="19">7 PM</option><option value="20">8 PM</option><option value="21">9 PM</option><option value="22">10 PM</option><option value="23">11 PM</option></select>
      <span class="hint">— reminders wait until they end</span></div>
    <div class="row rm-row"><label class="rm-chk inline"><input type="checkbox" id="rm-rev" onchange="saveReminders()"><span><b>Revision reminders for study videos</b></span></label>
      <span class="hint">after</span><input type="text" id="rm-revdays" style="max-width:140px" onchange="saveReminders()"><span class="hint">days</span></div>
    <p class="hint" id="rm-status" style="margin-top:8px">&nbsp;</p>
  </div>
  <div class="section hidden" id="sec-asked">
    <h2>💬 Asked — every question, its answer and its sources</h2>
    <div class="row" style="gap:8px;margin-bottom:10px"><input type="text" id="asked-q" placeholder="Search questions and answers…" oninput="renderAsked()" style="max-width:320px"></div>
    <div id="asked-root"><p class="hint">Loading…</p></div>
  </div>
  <div class="section hidden" id="sec-insights">
    <h2>✨ Insights — what the AI worked out</h2>
    <div id="ins-root"><p class="hint">Loading…</p></div>
  </div>
  <div class="section" id="sec-pet">
    <h2>🦜 Pet — Mitthu</h2>
    <div id="pet-root"><p class="hint">Loading…</p></div>
  </div>
  <div class="section">
    <h2>Dates</h2>
    <p class="hint" style="margin-bottom:10px">Dates are read with the same on-device parser macOS uses for “Add to Calendar”, anchored to the deadline word — so “Last date to Apply : Sep 12, 2026” lands on the 12th, not on a year digit. A date it isn’t sure about is marked <b>check date</b> in Brain, where 📅 fixes it.</p>
    <div class="row" style="align-items:center">
      <label class="hint">Numeric dates like 12/09/2026 mean:</label>
      <select id="set-dateorder" onchange="saveSettings()" style="max-width:260px">
        <option value="auto">Auto — follow this Mac’s region</option>
        <option value="dmy">Day first — 12 September</option>
        <option value="mdy">Month first — December 9</option>
      </select>
    </div>
    <div class="toggle-row" style="margin-top:12px"><div><b>Let Apple’s on-device model read tricky dates</b><div class="hint">Only for deadline lines the parser can’t resolve on its own — never for ordinary capture. Everything it returns is checked against the text before it becomes a reminder, and nothing leaves this Mac. Status: <b id="model-status">–</b></div></div><input type="checkbox" id="set-model" onchange="saveSettings()"></div>
  </div>
  <div class="section">
    <h2>Video sources (always count as video)</h2>
    <p class="hint" style="margin-bottom:10px">MitthuAI spots a playing video on its own — the player's timecode and controls on screen, /watch-style links, the display staying awake — so most sites work with nothing listed here. Add a domain or keyword to force it anyway, e.g. your college portal. One per line.</p>
    <textarea id="set-video" rows="4" placeholder="learn.mycollege.edu"></textarea>
    <div class="row" style="margin-top:10px"><button class="btn" onclick="saveSettings()">Save</button></div>
    <p class="hint" style="margin-top:14px;margin-bottom:6px"><b>Recent detections (videos &amp; dates)</b> — every decision with its reasons, so a missed lecture or an odd deadline explains itself:</p>
    <div id="detection-log" class="hint" style="white-space:pre-wrap;font-family:ui-monospace,monospace;font-size:11px">–</div>
  </div>
  <div class="section">
    <h2>Excluded apps (never captured)</h2>
    <textarea id="set-excluded" rows="5" placeholder="One app name per line"></textarea>
    <div class="row" style="margin-top:10px"><button class="btn" onclick="saveSettings()">Save</button></div>
  </div>
  <div class="section">
    <h2>Claude.ai web access (mitthuai account)</h2>
    <p class="hint" style="margin-bottom:8px">Sign in with your mitthuai account to use MitthuAI from Claude on the web. Login happens on mitthuai.com (Google Sign-In, identity only — we never read your email). Your memory stays on this Mac; the account only lets Claude reach it through a secure tunnel.</p>
    <p class="hint" style="margin-bottom:8px">Status: <b id="acct-status">…</b></p>
    <div class="row"><button class="btn" id="acct-btn" onclick="toggleAccount()">Connect account</button></div>
  </div>
  <div class="section">
    <h2>Connect AI clients (MCP) — local</h2>
    <p class="hint" style="margin-bottom:8px">Claude Code (terminal):</p>
    <code class="inline" id="mcp-code">…</code>
    <p class="hint" style="margin-top:12px;margin-bottom:8px">Claude Desktop — add to <code class="inline">claude_desktop_config.json</code>:</p>
    <code class="inline" id="mcp-desktop">…</code>
  </div>
  <div class="section">
    <h2>Data</h2>
    <p class="hint" id="data-counts">–</p>
    <div class="row" style="margin-top:10px">
      <label class="hint">Delete range: <input type="date" id="purge-from" style="width:auto"></label>
      <label class="hint">to <input type="date" id="purge-to" style="width:auto"></label>
      <button class="btn danger" onclick="purge()">Delete</button>
    </div>
  </div>
</div>

</main>
<script>
(function(){
  const p = new URLSearchParams(location.search);
  if (p.get('token')) { localStorage.setItem('hm_token', p.get('token')); history.replaceState({}, '', '/'); }
})();
const TOKEN = localStorage.getItem('hm_token') || '';
async function api(path, opts) {
  opts = opts || {};
  opts.headers = Object.assign({'Authorization': 'Bearer ' + TOKEN}, opts.headers || {});
  const r = await fetch(path, opts);
  if (!r.ok) throw new Error('api ' + r.status);
  return r.json();
}
function fmtDur(s) { s = Math.round(s); const h = Math.floor(s/3600), m = Math.floor((s%3600)/60); return h > 0 ? h + 'h ' + m + 'm' : m + 'm'; }
// 12-hour clock with AM/PM, built by hand so it reads the same on every
// machine regardless of the browser's locale.
function fmtTime(ts) {
  const d = new Date(ts*1000);
  const h = d.getHours(), m = d.getMinutes();
  return ((h % 12) || 12) + ':' + String(m).padStart(2, '0') + ' ' + (h < 12 ? 'AM' : 'PM');
}
function fmtDate(ts) { return todayStr(new Date(ts*1000)) + ' ' + fmtTime(ts); }
function esc(s) { const d = document.createElement('div'); d.textContent = s || ''; return d.innerHTML; }
// Title that opens its source (e.g. the watched video) when we have a URL.
function linkTitle(title, url) {
  return (url && (url.indexOf('http://') === 0 || url.indexOf('https://') === 0))
    ? '<a class="tlink" href="' + esc(url) + '" target="_blank" rel="noopener" onclick="event.stopPropagation()">' + esc(title) + ' ↗</a>'
    : esc(title);
}
function todayStr(d) { d = d || new Date(); const off = d.getTimezoneOffset(); return new Date(d.getTime() - off*60000).toISOString().slice(0,10); }

const CAT_COLORS = {'Study':'#4fd1a5','Entertainment':'#7c6cff','Work':'#ffb454','Other':'#5b6274','Idle':'#3a3f4d','Uncategorized':'#5b6274'};
const PALETTE = ['#7c6cff','#4fd1a5','#ffb454','#ff6b6b','#5b8def','#e879f9','#22d3ee','#a3e635'];
function catColor(c, i) { return CAT_COLORS[c] || PALETTE[(i||0) % PALETTE.length]; }
let CATEGORIES = ['Study','Entertainment','Work','Other'];

function show(tab) {
  if (tab === 'mitthu' || tab === 'pet') { localStorage.setItem('setPane', 'pet'); tab = 'settings'; }
  ['today','story','trends','search','brain','history','rules','settings','testing'].forEach(t => {
    document.getElementById('view-' + t).classList.toggle('hidden', t !== tab);
    document.getElementById('tab-' + t).classList.toggle('active', t === tab);
  });
  if (tab === 'today') loadToday();
  if (tab === 'story') loadStory(storyDate || todayStr());
  if (tab === 'trends') loadTrends();
  if (tab === 'brain') loadBrain();
  if (tab === 'history') loadHistory();
  if (tab === 'rules') loadRules();
  if (tab === 'testing') loadTesting();
  if (tab === 'settings') loadSettings();
  if (tab === 'settings') { loadPet(); setPane(localStorage.getItem('setPane') || 'general'); }
}

// Settings has two panes: General (everything else) and Pet. The choice is remembered.
function setPane(p) {
  if (!['general', 'pet', 'insights', 'asked'].includes(p)) p = 'general';
  localStorage.setItem('setPane', p);
  const paneOf = id => id === 'sec-pet' ? 'pet' : id === 'sec-insights' ? 'insights' : id === 'sec-asked' ? 'asked' : 'general';
  document.querySelectorAll('#view-settings > .section').forEach(sec => sec.classList.toggle('hidden', paneOf(sec.id) !== p));
  ['general', 'pet', 'insights', 'asked'].forEach(x => document.getElementById('set-sub-' + x).classList.toggle('active', x === p));
  if (p === 'insights') loadInsights();
  if (p === 'asked') loadAsked();
}

// ---- Settings → 💬 Asked: questions, answers and the sources behind them ----
let askedRows = [];
async function loadAsked() {
  try { askedRows = (await api('/api/mitthu/asks?limit=300')).rows; } catch (e) { askedRows = []; }
  renderAsked();
}
function renderAsked() {
  const root = document.getElementById('asked-root'); if (!root) return;
  const q = (document.getElementById('asked-q').value || '').toLowerCase();
  const rows = askedRows.filter(x => !q || ((x.title || '') + ' ' + (x.said || '')).toLowerCase().includes(q));
  let html = '', lastDay = '';
  rows.forEach(x => {
    const day = new Date(x.ts * 1000).toLocaleDateString(undefined, {weekday:'long', day:'numeric', month:'short'});
    if (day !== lastDay) { lastDay = day; html += '<div class="pt-day-h">' + day + '</div>'; }
    const lines = (x.said || '').split('\n').filter(Boolean);
    const links = (x.links || []).map(l => '<div class="ask-src">↗ ' + (l.url ? '<a href="' + mtEsc(l.url) + '" target="_blank" rel="noopener">' + mtEsc(l.title) + '</a>' : mtEsc(l.title)) +
      (l.due ? ' <span class="pt-tag">' + mtEsc(l.due) + '</span>' : '') + (l.from ? ' <span class="hint">· from ' + mtEsc(l.from) + '</span>' : '') +
      (l.full && l.full !== l.title ? '<div class="hint" style="margin-left:18px">' + mtEsc(l.full) + '</div>' : '') + '</div>').join('');
    html += '<div class="ins-card"><div class="ins-top"><b>' + mtEsc((x.title || '').replace(/^You asked: /, '')) + '</b>' +
      '<span class="hint" style="margin-left:auto">' + hm(x.ts) + (x.ms ? ' · ' + (x.ms / 1000).toFixed(1) + ' s' : '') + (x.provider ? ' · ' + mtEsc(x.provider) : '') + '</span></div>' +
      (lines.length ? lines.map((l, i) => '<div class="' + (i === 0 && !/^\p{Extended_Pictographic}/u.test(l) ? 'ask-greet' : 'ins-text') + '">' + mtEsc(l) + '</div>').join('')
                    : '<div class="ins-text ask-err">No answer — ' + mtEsc(x.error || 'the model didn’t reply') + '</div>') +
      (links ? '<div class="ask-srcs"><div class="k" style="margin:8px 0 4px">Sources</div>' + links + '</div>' : '') + '</div>';
  });
  root.innerHTML = html || '<p class="hint">' + (q ? 'Nothing matches.' : 'Double-click the parrot and ask anything — every question lands here with its sources.') + '</p>';
}

// ---- Settings → ✨ Insights: everything the AI worked out, over time -------
let insArea = '', insDays = 30;
async function loadInsights() {
  const root = document.getElementById('ins-root');
  let r; try { r = await api('/api/mitthu/insights?days=' + insDays); } catch (e) { root.innerHTML = '<p class="hint">Could not load.</p>'; return; }
  const chips = [['', 'Everything'], ['study', '📚 Study'], ['work', '💼 Work'], ['deadlines', '⏰ Deadlines'], ['recaps', '🏆 Recaps']].map(([k, t]) =>
    '<button class="pt-chip' + (insArea === k ? ' active' : '') + '" onclick="insArea=\'' + k + '\';loadInsights()">' + t + '</button>').join('');
  const range = '<select onchange="insDays=+this.value;loadInsights()">' + [[7,'Last 7 days'],[30,'Last 30 days'],[90,'Last 3 months'],[365,'Last year']].map(([v, t]) =>
    '<option value="' + v + '"' + (insDays === v ? ' selected' : '') + '>' + t + '</option>').join('') + '</select>';
  const keep = x => !insArea || (insArea === 'study' ? (x.area === 'study' || x.area === 'both') && ['insight','said'].includes(x.type)
    : insArea === 'work' ? (x.area === 'work' || x.area === 'both') && ['insight','said'].includes(x.type) : x.area === insArea);
  const rows = r.rows.filter(keep);
  const link = it => '<a href="' + mtEsc(it.url || '#brain') + '" target="_blank" rel="noopener">' + mtEsc(it.title) + ' ↗</a>' +
    (it.status && it.status !== 'open' ? ' <span class="pt-tag">' + mtEsc(it.status) + '</span>' : '') + (it.due ? ' <span class="hint">' + ptWhen(it.due) + '</span>' : '');
  const icon = {insight:'✨', important:'⭐', track:'⚠️', found:'🔎', held:'🤫', recap:'🏆', said:'💬'};
  const label = {insight:'Connecting the dots', important:'Mattered most', track:'Behind', found:'Found in what you read', held:'Held back as noise', recap:'Recap', said:'Mitthu said'};
  const weekOf = ts => { const d = new Date(ts * 1000); const m = new Date(d); m.setDate(d.getDate() - ((d.getDay() + 6) % 7)); return m; };
  let html = '', lastWeek = '', lastDay = '';
  rows.forEach(x => {
    const w = weekOf(x.ts).toDateString();
    if (w !== lastWeek) { lastWeek = w; html += '<div class="ins-week">Week of ' + weekOf(x.ts).toLocaleDateString(undefined, {day:'numeric', month:'short', year:'numeric'}) + '</div>'; lastDay = ''; }
    const day = new Date(x.ts * 1000).toDateString();
    if (day !== lastDay) { lastDay = day; html += '<div class="pt-day-h">' + new Date(x.ts * 1000).toLocaleDateString(undefined, {weekday:'long', day:'numeric', month:'short'}) + '</div>'; }
    const lbl = x.type === 'insight' ? (x.area === 'work' ? 'Suggestion' : 'Connecting the dots') : x.type === 'recap' ? (x.title || 'Recap') : label[x.type];
    const items = (x.items || []).map(it => '<div class="ins-item">' + link(it) + '</div>').join('');
    const list = (x.list || []).map(t => '<div class="ins-item">' + mtEsc(t) + '</div>').join('');
    html += '<div class="ins-card ins-' + x.type + '"><div class="ins-top"><span>' + icon[x.type] + '</span><b>' + mtEsc(lbl) + '</b>' +
      (x.type === 'track' ? '<span class="pt-tag pt-important">' + mtEsc(x.status) + '</span>' : '') +
      (x.area === 'study' || x.area === 'work' ? '<span class="pt-tag">' + (x.area === 'study' ? '📚 study' : '💼 work') + '</span>' : '') +
      '<span class="hint" style="margin-left:auto">' + hm(x.ts) + '</span></div>' +
      (x.text ? '<div class="ins-text">' + mtEsc(x.text) + '</div>' : '') + items + list +
      (x.why ? '<div class="hint">Why: ' + mtEsc(x.why) + '</div>' : '') +
      (x.type === 'held' && (x.items || [])[0] ? '<button class="btn ghost small" onclick="ptUnnoise(' + x.items[0].id + ', this)">It matters — remind me next time</button>' : '') + '</div>';
  });
  // Due in Brain: shown straight away, no waiting for the deadline or an AI check.
  const st = x => x === 'on track' ? '<span class="pt-tag pt-normal">on track</span>' : (x === 'behind' || x === 'at risk') ? '<span class="pt-tag pt-important">' + mtEsc(x) + '</span>' : '';
  const due = (r.due || []).map(x => '<div class="ins-item">' + (x.left === 'overdue' ? '⚠️ ' : '⏰ ') + link(x) +
    ' <span class="pt-tag">' + mtEsc(x.left) + '</span>' + st(x.status) + (x.spentSecs >= 60 ? ' <span class="hint">' + mtEsc(x.spent) + ' on it today</span>' : '') +
    (x.note ? ' <span class="hint">— ' + mtEsc(x.note) + '</span>' : '') + '</div>').join('');
  const revs = (r.revisions || []).map(x => '<div class="ins-item">📚 Rewatch ' + x.step + ' of 5 — ' + mtEsc(x.title) + '</div>').join('');
  const dueBox = (!insArea || insArea === 'deadlines' || insArea === 'study')
    ? '<div class="ins-card ins-due"><div class="ins-top"><span>📌</span><b>Due in Brain</b><span class="hint">overdue and the next 7 days</span>' +
      '<a class="hint" style="margin-left:auto" href="#brain" onclick="show(\'brain\');return false">Open Brain ›</a></div>' +
      (due || revs ? due + revs : '<div class="hint">Nothing due in the next 7 days.</div>') + '</div>' : '';
  root.innerHTML = '<div class="row" style="gap:6px;flex-wrap:wrap;align-items:center;margin-bottom:10px">' + chips + '<span style="flex:1"></span>' + range + '</div>' + dueBox +
    (r.smart ? '' : '<p class="hint">AI is off — turn on <b>Use AI</b> in 🦜 Pet to fill this.</p>') +
    (html || '<p class="hint">Nothing here yet for this range. As the AI checks your day, its insights collect here.</p>');
}

// ---- Settings → Pet (Mitthu) --------------------------------------------
// Ported from the StudyWell buddy settings; laid out like the other
// sections here and saved as you change things.
let ptData = null, ptDraft = null, ptTimer = null;
const mtEsc = v => String(v ?? '').replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');
async function loadPet() {
  try { ptData = await api('/api/mitthu'); } catch (e) { document.getElementById('pet-root').innerHTML = '<p class="hint">Could not load.</p>'; return; }
  ptDraft = JSON.parse(JSON.stringify(ptData.settings));
  ptRender();
}
const ptTog = (k, title, hint, obj, attrs) => '<div class="toggle-row"><div><b>' + title + '</b>' + (hint ? '<div class="hint">' + hint + '</div>' : '') +
  '</div><input type="checkbox" data-k="' + k + '"' + ((obj || ptDraft)[k] ? ' checked' : '') + ' ' + (attrs || '') + '></div>';
const ptIn = (k, label, obj, type, attrs) => '<label>' + label + '<input type="' + (type || 'text') + '" data-k="' + k + '" value="' + mtEsc((obj || ptDraft)[k]) + '" ' + (attrs || '') + '></label>';
const ptSel = (k, label, opts, obj) => '<label>' + label + '<select data-k="' + k + '">' + Object.entries(opts).map(([v, t]) =>
  '<option value="' + mtEsc(v) + '"' + (String((obj || ptDraft)[k]) === String(v) ? ' selected' : '') + '>' + mtEsc(t) + '</option>').join('') + '</select></label>';
function ptWhen(ts) { return ts ? new Date(ts * 1000).toLocaleString([], {weekday:'short', day:'numeric', month:'short', hour:'numeric', minute:'2-digit'}) : ''; }
function ptRender() {
  const d = ptDraft, D = ptData, st = D.status, name = mtEsc(d.petName);
  const pets = Object.fromEntries(D.pets.map(p => [p, p + (p === '🦜' ? ' parrot' : '')]));
  const aud = {study:'Study', work:'Work', any:'Always'};
  const questions = d.questions.map((q, i) => '<div class="pt-item" data-q="' + i + '">' +
    '<label class="rm-chk inline"><input type="checkbox" data-k="enabled"' + (q.enabled ? ' checked' : '') + '></label>' +
    '<input type="text" data-k="text" value="' + mtEsc(q.text) + '" maxlength="160" style="flex:1;min-width:220px">' +
    '<select data-k="audience">' + Object.entries(aud).map(([v, t]) => '<option value="' + v + '"' + (q.audience === v ? ' selected' : '') + '>' + t + '</option>').join('') + '</select>' +
    '<span class="hint">every</span><input type="number" data-k="every" value="' + q.every + '" min="1" max="60" style="width:58px"><span class="hint">days,</span>' +
    '<input type="time" data-k="from" value="' + q.from + '"><span class="hint">–</span><input type="time" data-k="until" value="' + q.until + '">' +
    '<button class="btn ghost small" data-do="question" data-id="' + q.id + '">Ask now</button></div>').join('');
  const memory = (D.memory || []).map(m => {
    let saved = m.kind === 'note' ? 'note' : (m.kind.endsWith('_plan') ? (m.kind === 'work_plan' ? 'work time ' : 'study time ') + ptWhen(m.start_ts) + ' – ' + new Date(m.end_ts * 1000).toLocaleTimeString([], {hour:'numeric', minute:'2-digit'})
      : 'Brain: ' + m.kind + (m.due_ts ? ', due ' + ptWhen(m.due_ts) : '') + (m.fact_status && m.fact_status !== 'open' ? ' (' + m.fact_status + ')' : ''));
    return '<div class="pt-mem"><div><span class="hint">' + ptWhen(m.ts) + '</span> · ' + mtEsc(m.question || '') + '<br><b>“' + mtEsc(m.answer || m.title) + '”</b>' +
      '<div class="hint">→ ' + mtEsc(m.title) + ' · ' + mtEsc(saved) + '</div></div><button class="btn ghost small" data-do="forget" data-id="' + m.id + '">Forget</button></div>';
  }).join('');
  const msgs = d.messages.map((m, i) => {
    const info = D.info[m.id] || {title: m.id, rule: ''}, pv = D.previews[m.id] || {};
    const n = m.id !== 'morning' && m.id !== 'evening';
    return '<div class="pt-msg" data-i="' + i + '"><div class="row" style="gap:8px;align-items:center;flex-wrap:wrap">' +
      '<label class="rm-chk inline"><input type="checkbox" data-k="enabled"' + (m.enabled ? ' checked' : '') + '><span><b>' + mtEsc(info.title) + '</b></span></label>' +
      '<span class="hint">' + mtEsc(info.rule) + '</span><span style="flex:1"></span>' +
      '<input type="time" data-k="start" value="' + m.start + '"><span class="hint">–</span><input type="time" data-k="end" value="' + m.end + '">' +
      (n ? '<span class="hint">N</span><input type="number" data-k="threshold" value="' + m.threshold + '" min="1" max="600" style="width:62px">' : '') +
      '<button class="btn ghost small" data-do="test" data-id="' + m.id + '">Try</button></div>' +
      '<input type="text" data-k="text" value="' + mtEsc(m.text) + '" maxlength="200" style="width:100%;margin-top:6px">' +
      '<div class="hint" style="margin-top:4px">Now: ' + mtEsc(pv.text || '') + ' <i>(' + mtEsc(pv.reason || '') + ')</i></div></div>';
  }).join('');
  const days = ['M','T','W','T','F','S','S'].map((x, i) => '<button class="pt-day" data-day="' + (i+1) + '" aria-pressed="' + d.weekdays.includes(i+1) + '">' + x + '</button>').join('');
  const pick = D.smartPick || {};
  const opt = (k, list) => '<select data-k="' + k + '">' + list.map(([v, t]) => '<option value="' + v + '"' + (String(d[k]) === String(v) ? ' selected' : '') + '>' + t + '</option>').join('') + '</select>';
  const btn = (act, t, id) => '<button class="btn ghost small" data-do="' + act + '"' + (id ? ' data-id="' + id + '"' : '') + '>' + t + '</button>';
  const ctl = html => '<div class="pt-ctl">' + html + '</div>';
  const card = (title, body) => '<div class="pt-card"><h3>' + title + '</h3>' + body + '</div>';
  // One small tile: title + switch on top, a short line, and its controls.
  const tile = (k, title, hint, extra) => '<div class="pt-tile' + (k && !d[k] ? ' off' : '') + '"><div class="pt-tile-top"><b>' + title + '</b>' +
    (k ? '<input type="checkbox" data-k="' + k + '"' + (d[k] ? ' checked' : '') + '>' : '') + '</div>' +
    (hint ? '<div class="hint">' + hint + '</div>' : '') + (extra ? '<div class="pt-tile-ctl">' + extra + '</div>' : '') + '</div>';
  document.getElementById('pet-root').innerHTML =
    '<div class="pt-head"><span class="pt-pill">' + (st.onDesktop ? '🟢 On desktop' : '⚪️ Hidden') + '</span><span class="pt-pill">' + mtEsc(st.blocked) + '</span><span class="pt-pill">💬 ' + st.sentToday + ' today</span>' +
      '<span style="flex:1"></span>' + btn('test', 'Say hi') + (st.paused ? btn('resume', 'Resume') : btn('snooze', 'Snooze ' + d.snooze + 'm') + btn('mute', 'Mute today')) + btn('home', 'Reset spot') + '</div>' +
    ptTog('visible', '🦜 ' + name + ' on the desktop', 'Drag it anywhere') +

    card('🎯 What matters most', '<div class="pt-seg">' + [['auto','🤖 Auto', D.today && d.priority === 'auto' ? 'now ' + D.today.priority : 'from your time'],['study','📚 Study','exams, revision'],['work','💼 Work','tasks, meetings'],['both','⚖️ Both','study + work']].map(([k, t, h]) =>
      '<button data-prio="' + k + '" aria-pressed="' + (d.priority === k) + '"><b>' + t + '</b><small>' + mtEsc(h) + '</small></button>').join('') + '</div>') +

    ptToday(D.today, name) +

    card('💬 Check-ins', '<div class="pt-grid">' +
      tile('followUps', '🔁 Follow-ups', '“Done yet?” near due', opt('followUpDays', [1,2,3,5,7].map(n => [n, n + 'd before'])) + opt('followUpsPerDay', [1,2,3,5].map(n => [n, n + '/day'])) + btn('followup', 'Try')) +
      tile('announceNew', '📥 New in Brain', 'Told right away') +
      tile(null, '📅 Meetings', 'Heads-up before', opt('meetingLead', [[0,'Off'],[5,'5 min'],[10,'10 min'],[15,'15 min'],[30,'30 min']])) +
      tile('eveningRound', '🌙 Evening round', 'One by one · ~' + mtEsc((D.dayEnd || '').split(' (')[0]), btn('round', 'Start now')) +
      tile('recaps', '🏆 Wins', 'Weekly & monthly', btn('recap', 'Week', 'week') + btn('recap', 'Month', 'month')) +
      tile('rewatchNudges', '📼 Missed rewatch', 'A nudge to rewatch') +
      tile('askVideos', '🎬 Videos', 'Study, work or fun?') +
      tile('askCategory', '🤔 What was this?', 'Long time on new stuff', opt('askCategoryMinutes', [15,30,45,60,90].map(n => [n, n + ' min']))) +
      tile('askUnsure', '❓ When unsure', 'Checks unclear dates') +
      tile('keepReminding', '🔥 Keep reminding', 'Urgent items until you act', opt('nagEvery', [[60,'every 1 h'],[120,'every 2 h'],[180,'every 3 h'],[240,'every 4 h']]) + btn('nag', 'Try')) +
      tile('casualQs', '💬 Casual questions', 'After a screen read', opt('chatsPerDay', [1,2,3,5,8].map(n => [n, n + '/day']))) +
      tile('planNudges', '⏱ Keep me on plan', 'During planned times') +
      tile('askQuestions', '📝 My questions', 'Exam, today’s plan…', opt('questionsPerDay', [1,2,3,4].map(n => [n, n + '/day'])) + btn('question', 'Ask')) +
      '</div>' +
      '<details class="rm-how"><summary>Questions (' + d.questions.length + ')</summary>' + questions + '</details>' +
      '<details class="rm-how"><summary>What ' + name + ' knows (' + (D.memory || []).length + ')</summary>' + (memory || '<p class="hint">Nothing yet.</p>') + '</details>') +

    card('🎨 Look',
      '<div class="ai-grid">' + ptIn('petName', 'Its name', d, 'text', 'maxlength="24"') + ptIn('name', 'Calls you', d, 'text', 'maxlength="24"') + ptSel('voice', 'Talks in', {light: 'Simple English, a little Hinglish', english: 'Simple English', hinglish: '🇮🇳 Hinglish'}) + ptSel('pet', 'Pet', pets) +
        ptSel('position', 'Corner', {'bottom-right':'Bottom right','bottom-left':'Bottom left','top-right':'Top right','top-left':'Top left'}) +
        ptSel('size', 'Size', {1:'Small',2:'Medium',3:'Large'}) + ptSel('surface', 'Bubble', {glass:'Liquid Glass',frost:'Frosted',solid:'Solid'}) +
        ptSel('clickStyle', 'Card text', {terminal:'Typing', instant:'Instant'}) + ptSel('clickSpeed', 'Speed', {fast:'Fast', normal:'Normal', slow:'Slow'}) +
        ptIn('seconds', 'Stays (sec)', d, 'number', 'min="5" max="60"') + '</div>' +
      '<div class="pt-grid">' + tile('motion', '🐾 Animate', 'Walks, naps, plays') + tile('tracking', '👀 Eyes follow', 'Needs Animate') +
        tile('reactionMotion', '🎉 Cheer', 'When it speaks') + tile('clickSummary', '👆 Click for today', 'Double-click to ask') + '</div>') +

    card('🗣 Messages',
      '<div class="pt-grid">' + tile('talk', '💡 Speaks up', 'Tips about your day') +
        tile('pulse', '⏱ Regular updates', 'Today, usual time, week, coming up · AI writes ahead', opt('pulseEvery', (d.testing ? [[5,'every 5 min 🧪']] : []).concat([[10,'every 10 min'],[15,'every 15 min'],[20,'every 20 min'],[30,'every 30 min'],[60,'every 1 h']])) + btn('pulse', 'Try')) + tile('handlesReminders', '⏰ Says reminders', 'Instead of banners') +
        tile('testing', '🧪 Testing', '👍/👎 on every message · <a href="#testing" onclick="show(\'testing\');return false">Testing tab</a> · 5-min updates') + '</div>' +
      '<details class="rm-how"><summary>Messages (' + d.messages.length + ')</summary><p class="hint">' + D.tokens.split(' ').map(t => '<code>{' + t + '}</code>').join(' ') + '</p>' + msgs + '</details>' +
      '<details class="rm-how"><summary>When it may speak</summary><div class="pt-days">' + days + '</div>' +
        '<div class="ai-grid">' + ptIn('start', 'From', d, 'time') + ptIn('end', 'Until', d, 'time') + ptIn('gap', 'Gap (min)', d, 'number', 'min="5" max="360"') +
        ptIn('limit', 'Per day', d, 'number', 'min="0" max="30"') + ptIn('snooze', 'Snooze (min)', d, 'number', 'min="5" max="240"') + ptIn('idleMinutes', 'Away after (min)', d, 'number', 'min="1" max="120"') + '</div>' +
        ptTog('idle', 'Wait while I’m away', '') + '</details>') +

    card('✨ AI',
      '<div class="pt-grid">' +
      tile('smart', '🧠 Use AI', mtEsc(D.aiName || 'not set') + (D.aiReady ? ' ✓' : '') + ' · <a href="#" onclick="setPane(\'general\');return false">change</a>',
           opt('smartEvery', [[30,'every 30 min'],[60,'every 1 h'],[120,'every 2 h'],[180,'every 3 h'],[240,'every 4 h'],[360,'every 6 h']]) + btn('smart', 'Check')) +
      tile('hourlyNotes', '📝 Screen reads', 'Notes + deadlines' + (D.notesUntil ? ' · read up to ' + new Date(D.notesUntil * 1000).toLocaleTimeString([], {hour:'numeric', minute:'2-digit'}) : ''),
           opt('readsPerHour', [[1,'1× / hour'],[2,'2× / hour'],[3,'3× / hour'],[4,'4× / hour'],[6,'6× / hour'],[10,'10× / hour'],[12,'12× / hour']]) + btn('notes', 'Read now')) +
      tile('tellInsights', '💡 Tell me what it notices', 'Through ' + mtEsc(d.petName || 'Mitthu')) +
      tile('daySession', '🧵 One session a day', 'Claude / Antigravity keep the day’s thread' + (D.sessionTurns ? ' · ' + D.sessionTurns + ' reads today' : '')) +
      tile('', '⚡ AI calls / hour', (D.aiCallsHour || 0) + ' used · cap ' + (D.aiBudget || d.aiPerHour) + ' · your asks always go', opt('aiPerHour', [[3,'3'],[4,'4'],[6,'6'],[8,'8'],[12,'12'],[16,'16'],[20,'20']])) +
      (d.hourlyNotes ? '' : tile('scanText', '🔎 Find deadlines', 'In new lines you read', opt('scanEvery', [[30,'every 30 min'],[60,'every 1 h'],[120,'every 2 h'],[240,'every 4 h']]) + btn('scan', 'Read'))) +
      tile('smartReminders', '✍️ Reword reminders', 'Clearer, with why') +
      tile('smartSkipNoise', '🤫 Hold back noise', 'Undo in the Log') +
      tile('aiWrites', '🪄 Write ahead', 'Questions ready in time') +
      '</div>' +
      '<div class="k" style="margin:12px 0 6px">About me</div>' +
      '<textarea data-k="aiContext" rows="2" maxlength="800" placeholder="e.g. GATE 2027 · IITM BS · StudyWell is my project">' + mtEsc(d.aiContext) + '</textarea>' +
      (pick.at ? '<p class="hint">Last: ' + (pick.say ? '“' + mtEsc(pick.say) + '”' : 'nothing worth saying') + '</p>' : '') +
      '<span class="hint" id="pt-smart-out"></span>' +
      '<details class="rm-how"><summary>Lines written ahead (' + (D.lines || []).length + ')</summary>' +
        ((D.lines || []).map(l => '<div class="pt-mem"><div><span class="hint">' + (l.show_ts ? '🕒 shows ' + ptWhen(l.show_ts) + ' · ' : '') + 'written ' + ptWhen(l.created_ts) + '</span><br>' + mtEsc(l.text) + '</div></div>').join('') || '<p class="hint">None yet.</p>') + btn('prepare', 'Write now') + '</details>' +
      '<details class="rm-how"><summary>What the AI is told</summary><pre class="pt-pre">' + mtEsc(D.aiTold || '') + '</pre></details>' +
      '<details class="rm-how" id="pt-logbox"><summary>Log</summary><div id="pet-log"><p class="hint">Loading…</p></div></details>') +
    '<p class="hint" id="pt-status" style="margin-top:8px">&nbsp;</p>';
  document.getElementById('pt-logbox').addEventListener('toggle', e => { if (e.target.open) ptLoadLog(); });
  ptSync();
}
function ptToday(t, name) {
  if (!t) return '';
  const max = Math.max(1, ...(t.bars || []).map(b => b.secs));
  const bars = (t.bars || []).map(b => '<div class="pt-bar"><span>' + mtEsc(b.label) + '</span><i style="width:' + Math.max(3, Math.round(b.secs / max * 100)) + '%"></i><b>' + mtEsc(b.dur) + '</b></div>').join('');
  const st = x => x === 'on track' ? '<span class="pt-tag pt-normal">on track</span>' : (x === 'behind' || x === 'at risk') ? '<span class="pt-tag pt-important">' + mtEsc(x) + '</span>' : '';
  const dls = (t.deadlines || []).map(x => '<div class="pt-dl"><span>' + mtEsc(x.title) + '</span><span class="hint">' + mtEsc(x.left) + (x.spentSecs >= 60 ? ' · ' + mtEsc(x.spent) + ' on it today' : '') + '</span>' + st(x.status) + (x.note ? '<span class="hint">' + mtEsc(x.note) + '</span>' : '') + '</div>').join('');
  const plans = (t.plans || []).map(p => '<div class="pt-dl"><span>' + (p.kind === 'work_plan' ? '💼 ' : '🗓 ') + mtEsc(p.title) + '</span><span class="hint">' + mtEsc(p.range) + '</span></div>').join('');
  return '<div class="k" style="margin:16px 0 6px">Today, as ' + name + ' sees it</div><div class="pt-today">' +
    '<div><div class="hint" style="margin-bottom:4px">' + mtEsc(t.barsTitle.toLowerCase().replace(/^./, c => c.toUpperCase())) + ' · ' + mtEsc(t.progress) + '</div>' + (bars || '<p class="hint">Nothing yet today.</p>') + '</div>' +
    '<div>' + (dls ? '<div class="hint" style="margin-bottom:4px">Deadlines this week</div>' + dls : '<p class="hint">No deadlines this week.</p>') +
      (plans ? '<div class="hint" style="margin:8px 0 4px">Plans</div>' + plans : '') + '</div></div>' +
    (t.insight ? '<p class="pt-insight">✨ <b>' + (t.priority === 'work' ? 'Suggestion' : 'Connecting the dots') + ':</b> ' + mtEsc(t.insight) + '</p>' : '<p class="hint">With AI on, ' + name + ' adds ' + (t.priority === 'work' ? 'a suggestion for what to do next' : 'a line connecting what you studied this week') + ', and says if each deadline is on track.</p>');
}
function ptSync() {
  const root = document.getElementById('pet-root'), d = ptDraft;
  const q = k => root.querySelector('[data-k="' + k + '"]:not(.pt-item [data-k]):not(.pt-msg [data-k])');
  const dis = (k, v) => { const el = q(k); if (el) el.disabled = v; };
  dis('tracking', !d.motion);
  dis('clickStyle', !d.clickSummary); dis('clickSpeed', !d.clickSummary || d.clickStyle !== 'terminal');
  ['smartEvery','smartReminders','scanText','scanEvery'].forEach(k => dis(k, !d.smart));
  dis('smartSkipNoise', !d.smart || !d.smartReminders);
  dis('scanEvery', !d.smart || !d.scanText);
  dis('questionsPerDay', !d.askQuestions && !d.askUnsure);
  dis('askCategoryMinutes', !d.askCategory);
  dis('followUpDays', !d.followUps); dis('followUpsPerDay', !d.followUps && !d.rewatchNudges);
}
function ptSave(now) {
  clearTimeout(ptTimer);
  const st = document.getElementById('pt-status'); if (st) st.textContent = 'Saving…';
  ptTimer = setTimeout(async () => {
    try {
      await api('/api/mitthu', {method:'POST', body: JSON.stringify({action:'save', settings: ptDraft})});
      if (st) st.textContent = 'Saved ✓';
    } catch (e) { if (st) st.textContent = 'Error: ' + e.message; }
  }, now ? 0 : 500);
}
function ptChange(e) {
  const t = e.target; if (!t.closest || !t.closest('#pet-root') || !t.dataset.k) return;
  if (t.type === 'checkbox' && t.parentElement.classList.contains('pt-tile-top')) t.closest('.pt-tile').classList.toggle('off', !t.checked);
  const qi = t.closest('.pt-item'), mi = t.closest('.pt-msg');
  const obj = qi ? ptDraft.questions[+qi.dataset.q] : mi ? ptDraft.messages[+mi.dataset.i] : ptDraft;
  let v = t.type === 'checkbox' ? t.checked : t.type === 'number' ? (parseInt(t.value, 10) || 0) : t.value;
  if (['size','smartEvery','scanEvery','questionsPerDay','followUpDays','followUpsPerDay','askCategoryMinutes','meetingLead','aiPerHour','readsPerHour','nagEvery','chatsPerDay','pulseEvery'].includes(t.dataset.k)) v = parseInt(v, 10);
  obj[t.dataset.k] = v;
  ptSync();
  if (t.dataset.k === 'testing') {
    // Testing changes what's on offer (5-min updates, the Testing tab): save, then redraw.
    if (!v && ptDraft.pulseEvery === 5) ptDraft.pulseEvery = 15;
    clearTimeout(ptTimer);
    api('/api/mitthu', {method:'POST', body: JSON.stringify({action:'save', settings: ptDraft})}).then(() => { loadPet(); testingNav(); }).catch(() => {});
    return;
  }
  ptSave(t.type === 'checkbox' || t.tagName === 'SELECT');
}
document.addEventListener('change', ptChange);
document.addEventListener('input', e => { if (e.target.type === 'text' || e.target.type === 'number' || e.target.tagName === 'TEXTAREA') ptChange(e); });
document.addEventListener('click', async e => {
  const b = e.target.closest && e.target.closest('#pet-root button'); if (!b) return;
  const out = document.getElementById('pt-status');
  if (b.dataset.prio) {
    ptDraft.priority = b.dataset.prio; ptDraft.askedPriority = true;
    document.querySelectorAll('#pet-root [data-prio]').forEach(x => x.setAttribute('aria-pressed', x.dataset.prio === ptDraft.priority));
    ptSave(true); return;
  }
  if (b.dataset.day) {
    const n = +b.dataset.day, w = ptDraft.weekdays;
    ptDraft.weekdays = w.includes(n) ? w.filter(x => x !== n) : [...w, n].sort();
    b.setAttribute('aria-pressed', ptDraft.weekdays.includes(n)); ptSave(true); return;
  }
  const act = b.dataset.do; if (!act) return;
  try {
    if (act === 'test') {
      const r = await api('/api/mitthu', {method:'POST', body: JSON.stringify({action:'test', id: b.dataset.id || null})});
      out.textContent = r.onDesktop ? 'Look at ' + ptDraft.petName + '.' : 'Turn on “Keep on the desktop” to see it.';
    } else if (act === 'round') {
      await api('/api/mitthu', {method:'POST', body: JSON.stringify({action:'round'})});
      out.textContent = 'Started — look beside ' + (ptDraft.petName || 'Mitthu') + '.';
    } else if (act === 'prepare') {
      b.disabled = true; out.textContent = 'Writing…';
      const r = await api('/api/mitthu', {method:'POST', body: JSON.stringify({action:'prepare'})});
      out.textContent = 'Wrote ' + r.saved + ' line' + (r.saved === 1 ? '' : 's') + '.'; await loadPet();
    } else if (act === 'recap') {
      b.disabled = true; out.textContent = 'Putting your ' + b.dataset.id + ' together…';
      const r = await api('/api/mitthu', {method:'POST', body: JSON.stringify({action:'recap', kind: b.dataset.id})});
      out.textContent = r.ok ? r.text : 'Nothing to recap yet.'; b.disabled = false;
    } else if (act === 'followup') {
      const r = await api('/api/mitthu', {method:'POST', body: JSON.stringify({action:'followup'})});
      out.textContent = r.ok ? ptDraft.petName + ' is following up on your nearest deadline — look at the desktop.' : r.error;
    } else if (act === 'question') {
      await api('/api/mitthu', {method:'POST', body: JSON.stringify({action:'question', id: b.dataset.id || null})});
      out.textContent = ptDraft.petName + ' is asking on the desktop — click the box to answer.';
    } else if (act === 'forget') {
      await api('/api/mitthu', {method:'POST', body: JSON.stringify({action:'forget', id: +b.dataset.id})});
      b.closest('.pt-mem').remove();
    } else if (act === 'pulse') {
      const r = await api('/api/mitthu', {method:'POST', body: JSON.stringify({action: 'pulse'})});
      out.textContent = r.ok ? 'On the desktop: “' + r.said + '”' : r.error;
    } else if (act === 'nag') {
      const r = await api('/api/mitthu', {method:'POST', body: JSON.stringify({action: 'nag'})});
      out.textContent = r.ok ? 'On the desktop: “' + r.said + '”' : r.error;
    } else if (act === 'notes') {
      const o = document.getElementById('pt-smart-out'); o.textContent = 'Reading the last hour…'; b.disabled = true;
      const r = await api('/api/mitthu', {method:'POST', body: JSON.stringify({action: 'notes'})});
      o.innerHTML = r.error ? '✗ ' + mtEsc(r.error) : (r.cards ? '✓ ' + r.cards + ' note' + (r.cards === 1 ? '' : 's') + ' — <a href="#" onclick="show(\'brain\');brTab(\'days\');return false">see in Brain → Days</a>' : 'Nothing new to note — all read up to now.') + (r.told ? ' · 💡 ' + mtEsc(r.told) : '');
      b.disabled = false;
    } else if (act === 'smart' || act === 'scan') {
      const o = document.getElementById('pt-smart-out'); o.textContent = act === 'scan' ? 'Reading…' : 'Asking…'; b.disabled = true;
      const r = await api('/api/mitthu', {method:'POST', body: JSON.stringify({action: act})});
      if (act === 'scan') o.textContent = r.error ? '✗ ' + r.error : (r.sent ? 'Read ' + r.sent + ' new lines — ' + (r.added.length ? 'saved to Brain: ' + r.added.join('; ') : 'nothing that looked real.') : 'No new lines with a date since the last read.');
      else o.textContent = r.ok ? (r.said ? 'Said: “' + r.said + '”' : 'Nothing worth saying right now.') : '✗ ' + r.error;
      b.disabled = false;
      if (document.getElementById('pt-logbox').open) ptLoadLog();
    } else {
      await api('/api/mitthu', {method:'POST', body: JSON.stringify({action: act})});
      await loadPet();
    }
  } catch (err) { out.textContent = 'Error: ' + err.message; b.disabled = false; }
});
let ptLogKind = '';
const ptKinds = {said:['💬','Said'], smart:['✨','AI check'], review:['🧠','AI read a reminder'], held:['🤫','Held back'], reminder:['⏰','Reminder'],
  choice:['✅','Choice'], question:['❓','Asked'], answer:['📝','You answered'], plan:['🗓','Plan'], scan:['🔎','AI read new text'], recap:['🏆','Recap'], new:['📥','New in Brain'], round:['🌙','Evening round'], prep:['✍️','AI wrote ahead'], ask:['💬','You asked']};
async function ptLoadLog() {
  const box = document.getElementById('pet-log');
  let r; try { r = await api('/api/mitthu/log?limit=200' + (ptLogKind ? '&kind=' + ptLogKind : '')); } catch (e) { box.innerHTML = '<p class="hint">Could not load the log.</p>'; return; }
  const chips = [['', 'Everything'], ['ai', 'AI only'], ['reminders', 'Reminders'], ['said', 'Messages & answers']].map(([k, t]) =>
    '<button class="pt-chip' + (ptLogKind === k ? ' active' : '') + '" onclick="ptLogKind=\'' + k + '\';ptLoadLog()">' + t + '</button>').join('');
  const day = ts => { const d = new Date(ts * 1000); return d.toDateString() === new Date().toDateString() ? 'Today' : d.toLocaleDateString(undefined, {weekday:'long', day:'numeric', month:'short'}); };
  let last = '';
  const rows = r.rows.map(x => {
    const k = ptKinds[x.kind] || ['•', x.kind];
    let dec = null; try { dec = x.decision ? JSON.parse(x.decision) : null; } catch (e) {}
    const head = day(x.ts) !== last ? '<div class="pt-day-h">' + (last = day(x.ts)) + '</div>' : '';
    const tags = [];
    if (dec && dec.verdict) tags.push('<span class="pt-tag pt-' + mtEsc(dec.verdict) + '">' + mtEsc(dec.verdict) + '</span>');
    if (dec && dec.urgency && dec.urgency !== 'none') tags.push('<span class="pt-tag pt-' + (dec.urgency === 'high' ? 'important' : 'normal') + '">' + mtEsc(dec.urgency) + '</span>');
    if (x.provider) tags.push('<span class="pt-tag">' + mtEsc(x.provider) + (x.ms ? ' · ' + (x.ms / 1000).toFixed(1) + 's' : '') + '</span>');
    return head + '<div class="pt-log"><div class="pt-log-top"><span>' + k[0] + '</span><span class="hint">' + hm(x.ts) + '</span><b>' + mtEsc(x.title || k[1]) + '</b>' + tags.join('') + '</div>' +
      (x.said ? '<div class="pt-log-sub">“' + mtEsc(x.said) + '”</div>' : '') +
      (x.kind === 'answer' && x.input && !x.provider ? '<div class="pt-log-sub hint">You wrote: ' + mtEsc(x.input) + '</div>' : '') +
      (dec && dec.why ? '<div class="pt-log-sub hint">Why: ' + mtEsc(dec.why) + '</div>' : '') +
      (dec && dec.skipped && dec.skipped.length ? '<div class="pt-log-sub hint">Skipped: ' + dec.skipped.map(mtEsc).join('; ') + '</div>' : '') +
      (x.error ? '<div class="pt-log-sub" style="color:#ff7b7b">✗ ' + mtEsc(x.error) + '</div>' : '') +
      (x.kind === 'held' && x.fact_id ? '<div class="pt-log-sub"><button class="btn ghost small" onclick="ptUnnoise(' + x.fact_id + ', this)">It matters — remind me next time</button></div>' : '') +
      (x.provider && (x.input || x.output) ? '<details class="pt-log-sub"><summary class="hint" style="cursor:pointer">What was sent and what came back</summary>' +
        (x.input ? '<pre class="pt-pre">' + mtEsc(x.input) + '</pre>' : '') + (x.output ? '<pre class="pt-pre">' + mtEsc(x.output) + '</pre>' : '') + '</details>' : '') + '</div>';
  }).join('');
  box.innerHTML = '<div class="row" style="gap:6px;flex-wrap:wrap;align-items:center;margin:8px 0">' + chips +
    '<span style="flex:1"></span><button class="btn ghost small" onclick="ptLoadLog()">Refresh</button><button class="btn ghost small" onclick="ptClearLog()">Clear</button></div>' +
    '<p class="hint">Kept 90 days, on this Mac only.</p>' + (rows || '<p class="hint">Nothing yet.</p>');
}
async function ptUnnoise(id, btn) {
  await api('/api/mitthu', {method:'POST', body: JSON.stringify({action:'unnoise', fact_id: id})});
  btn.textContent = 'OK — it will be shown next time'; btn.disabled = true;
}
async function ptClearLog() {
  if (!confirm('Delete the whole Mitthu log? This can’t be undone.')) return;
  await api('/api/mitthu', {method:'POST', body: JSON.stringify({action:'clear_log'})}); ptLoadLog();
}

// ---- Story: day, week and month ----------------------------------------
let stMode = 'day', storyDate = null, storyData = null, storyAll = false, periodData = null, stSeq = 0;
const sleep = ms => new Promise(r => setTimeout(r, ms));
function hm(ts) { return new Date(ts*1000).toLocaleTimeString([], {hour:'numeric', minute:'2-digit'}); }
function dOf(s) { return new Date(s + 'T12:00:00'); }
function storyDayName(d) {
  const t = todayStr(), y = new Date(); y.setDate(y.getDate() - 1);
  const name = dOf(d).toLocaleDateString(undefined, {weekday:'long', day:'numeric', month:'short'});
  return d === t ? 'Today · ' + name : d === todayStr(y) ? 'Yesterday · ' + name : name;
}
function loadStory(d) { stJump(d || storyDate || todayStr()); }
function stSetMode(m) {
  stMode = m;
  ['day','week','month'].forEach(x => document.getElementById('st-m-' + x).classList.toggle('on', x === m));
  stGo(storyDate || todayStr(), 0);
}
function stJump(d) { stGo(d > todayStr() ? todayStr() : d, 0); }
function stShift(n) {
  const dt = dOf(storyDate || todayStr());
  if (stMode === 'day') dt.setDate(dt.getDate() + n);
  else if (stMode === 'week') dt.setDate(dt.getDate() + 7 * n);
  else { dt.setDate(1); dt.setMonth(dt.getMonth() + n); }
  const d = todayStr(dt);
  if (n > 0 && stPeriodStart(d) > todayStr()) return;
  stGo(d > todayStr() ? todayStr() : d, n);
}
function stPeriodStart(d) {
  const dt = dOf(d);
  if (stMode === 'week') { const wd = (dt.getDay() + 6) % 7; dt.setDate(dt.getDate() - wd); }
  if (stMode === 'month') dt.setDate(1);
  return todayStr(dt);
}
// Going forward the old page leaves to the left and the new one comes in
// from the right; going back, the other way round — like turning pages.
async function stGo(d, dir) {
  const seq = ++stSeq;
  storyDate = d; storyAll = false;
  document.getElementById('st-pick').value = d;
  const wrap = document.getElementById('st-wrap');
  const out = dir > 0 ? -60 : 60;
  if (dir) { wrap.style.transition = 'transform .16s ease, opacity .16s ease'; wrap.style.transform = 'translateX(' + out + 'px)'; wrap.style.opacity = '0'; }
  const url = '/api/story?date=' + d + (stMode === 'day' ? '' : '&period=' + stMode);
  let data = null;
  try { [data] = await Promise.all([api(url), dir ? sleep(160) : null]); } catch (e) { data = null; }
  if (seq !== stSeq) return;              // a newer page was asked for meanwhile
  document.getElementById('st-dayview').classList.toggle('hidden', stMode !== 'day');
  document.getElementById('st-periodview').classList.toggle('hidden', stMode === 'day');
  if (stMode === 'day') { storyData = data; renderStory(); document.getElementById('st-day').textContent = storyDayName(d); }
  else { periodData = data; renderPeriod(); document.getElementById('st-day').textContent = data ? data.title : '–'; }
  const nextStart = (() => { const t = dOf(d); if (stMode === 'day') t.setDate(t.getDate() + 1); else if (stMode === 'week') t.setDate(t.getDate() + 7); else { t.setDate(1); t.setMonth(t.getMonth() + 1); } return stPeriodStart(todayStr(t)); })();
  document.getElementById('st-next').disabled = nextStart > todayStr();
  aiReset();
  if (dir) {
    wrap.style.transition = 'none'; wrap.style.transform = 'translateX(' + (-out) + 'px)';
    void wrap.offsetWidth;
    wrap.style.transition = 'transform .2s ease, opacity .2s ease'; wrap.style.transform = 'translateX(0)'; wrap.style.opacity = '1';
  }
}
function kindMap(list) { const K = {}; list.forEach(k => K[k.id] = k); return K; }
function renderStory() {
  const s = storyData;
  const $ = id => document.getElementById(id);
  if (!s || s.empty) {
    $('st-headline').textContent = s ? s.headline : 'Could not load this day.';
    ['st-summary','st-bar','st-legend','st-strip','st-hours','st-acts','st-ins','st-tip'].forEach(i => $(i).innerHTML = '');
    $('st-more').style.display = 'none';
    return;
  }
  const K = kindMap(s.kinds);
  $('st-headline').textContent = s.headline;
  $('st-summary').textContent = s.summary;
  const shown = s.kinds.filter(k => k.secs >= 60);
  $('st-bar').innerHTML = shown.map(k =>
    '<span style="flex:' + k.secs + ';background:' + k.color + '" title="' + esc(k.label) + ': ' + fmtDur(k.secs) + '"></span>').join('');
  $('st-legend').innerHTML = shown.slice().sort((a,b) => b.secs - a.secs).map(k =>
    '<span><i style="background:' + k.color + '"></i>' + esc(k.label) + '<b>' + fmtDur(k.secs) + '</b></span>').join('');
  $('st-strip').innerHTML = s.slots.map(x => {
    const k = K[x.kind];
    const tip = hm(x.ts) + (k ? ' — ' + k.label : x.secs > 0 ? ' — a little of everything' : ' — away');
    return '<span title="' + esc(tip) + '"' + (k ? ' style="background:' + k.color + '"' : '') + '></span>';
  }).join('');
  const hours = [];
  for (let i = 0; i < s.slots.length; i += 6) hours.push('<span>' + new Date(s.slots[i].ts*1000).toLocaleTimeString([], {hour:'numeric'}) + '</span>');
  $('st-hours').innerHTML = hours.join('');
  const acts = s.activities.filter(a => a.secs >= 60);
  const list = storyAll ? acts : acts.slice(0, 10);
  $('st-acts').innerHTML = list.map(a => {
    const k = K[a.kind] || K.other;
    return '<tr><td><div class="what">' + esc(a.label) + '</div><div class="sub">' + esc(a.app) + '</div></td>' +
      '<td><span class="st-kind"><i style="background:' + k.color + '"></i>' + esc(k.label) + '</span></td>' +
      '<td class="num">' + fmtDur(a.secs) + '</td>' +
      '<td class="num">' + hm(a.first) + ' – ' + hm(a.last) + '<div class="sub">' + (a.visits > 1 ? a.visits + ' visits' : 'one go') + '</div></td></tr>';
  }).join('');
  $('st-more').style.display = acts.length > 10 ? '' : 'none';
  $('st-more').textContent = storyAll ? 'Show fewer' : 'Show all ' + acts.length;
  $('st-ins').innerHTML = s.insights.map(i =>
    '<li class="' + esc(i.tone) + '"><span>' + esc(i.icon) + '</span><span>' + esc(i.text) + '</span></li>').join('');
  $('st-tip').textContent = s.tip;
}
function renderPeriod() {
  const p = periodData, $ = id => document.getElementById(id);
  if (!p) { $('sp-cards').innerHTML = '<div class="card">Could not load this period.</div>'; return; }
  const K = kindMap(p.kinds);
  // Insight cards: a number, a few words, and the change vs the span before.
  $('sp-cards').innerHTML = p.cards.map(c => {
    let delta = '';
    if (c.delta !== undefined && isFinite(c.delta)) {
      const pct = Math.round(c.delta * 100);
      delta = '<span class="dl">' + (pct >= 0 ? '▲ ' : '▼ ') + Math.abs(pct) + '% vs last ' + (p.period === 'month' ? 'month' : 'week') + '</span>';
    }
    return '<div class="sp-card ' + esc(c.tone) + '"><div class="ic">' + esc(c.icon) + '</div><div class="v">' + esc(c.value) + '</div>' +
      '<div class="l">' + esc(c.label) + '</div>' + delta + '</div>';
  }).join('');
  // Stacked column per day.
  const max = Math.max(1, ...p.days.map(d => d.active));
  const order = p.kinds.map(k => k.id);
  $('sp-cols').innerHTML = p.days.map((d, i) => {
    const dt = dOf(d.date);
    const lab = p.period === 'week' ? dt.toLocaleDateString(undefined, {weekday:'short'}) + ' ' + dt.getDate()
                                    : String(dt.getDate());
    const showLab = p.period === 'week' || i === 0 || (i + 1) % 5 === 0;
    const segs = order.filter(k => (d.kinds[k] || 0) >= 60).map(k =>
      '<span style="flex:' + d.kinds[k] + ';background:' + K[k].color + '"></span>').join('');
    const tip = dt.toLocaleDateString(undefined, {weekday:'short', day:'numeric', month:'short'}) + ' — ' +
      (d.future ? 'not yet' : fmtDur(d.active) + order.filter(k => (d.kinds[k] || 0) >= 300).map(k => ' · ' + K[k].label + ' ' + fmtDur(d.kinds[k])).join(''));
    return '<div class="col' + (d.future ? ' future' : '') + '" title="' + esc(tip) + '"' + (d.future ? '' : ' onclick="stMode=\'day\';stSetMode(\'day\');stJump(\'' + d.date + '\')"') + '>' +
      '<div class="stack" style="height:' + (d.active / max * 100) + '%">' + segs + '</div>' +
      '<div class="lab">' + (showLab ? esc(lab) : '&nbsp;') + '</div></div>';
  }).join('');
  $('sp-legend').innerHTML = p.kinds.filter(k => k.secs >= 60).sort((a,b) => b.secs - a.secs).map(k =>
    '<span><i style="background:' + k.color + '"></i>' + esc(k.label) + '<b>' + fmtDur(k.secs) + '</b></span>').join('');
  // Top activities as bars.
  const tmax = Math.max(1, ...p.top.map(t => t.secs));
  $('sp-top').innerHTML = p.top.map(t => {
    const k = K[t.kind] || K.other;
    return '<div class="sp-trow" title="' + esc(t.label) + '"><div class="nm">' + esc(t.label) + '</div>' +
      '<div class="tr"><span style="width:' + (t.secs / tmax * 100) + '%;background:' + k.color + '"></span></div>' +
      '<div class="tv">' + fmtDur(t.secs) + '<span> · ' + t.days + 'd</span></div></div>';
  }).join('') || '<div class="hint">Nothing recorded.</div>';
  // Study by hour of day.
  const hmax = Math.max(1, ...p.study_by_hour);
  $('sp-hours').innerHTML = p.study_by_hour.map((v, h) =>
    '<span title="' + (h % 12 || 12) + (h < 12 ? ' AM' : ' PM') + ' — ' + fmtDur(v) + ' studied" style="height:' + Math.max(v > 0 ? 6 : 2, v / hmax * 100) + '%' + (v > 0 ? '' : ';opacity:.25') + '"></span>').join('');
  $('sp-facts').innerHTML = p.facts.map(f => '<li><span>' + esc(f.icon) + '</span>' + esc(f.text) + '</li>').join('') ||
    '<li class="hint">Not enough data yet.</li>';
}
document.addEventListener('keydown', e => {
  if (document.getElementById('view-story').classList.contains('hidden')) return;
  if (['INPUT','TEXTAREA','SELECT'].includes(document.activeElement.tagName)) return;
  if (e.key === 'ArrowLeft') stShift(-1);
  if (e.key === 'ArrowRight') stShift(1);
});
(function () {
  let acc = 0, lock = 0, tx = null;
  const view = () => document.getElementById('view-story');
  window.addEventListener('wheel', e => {
    if (view().classList.contains('hidden') || Math.abs(e.deltaX) < Math.abs(e.deltaY)) return;
    const now = Date.now();
    if (now < lock) { e.preventDefault(); return; }
    acc += e.deltaX;
    if (Math.abs(acc) > 120) { stShift(acc > 0 ? 1 : -1); acc = 0; lock = now + 700; }
    e.preventDefault();
  }, {passive:false});
  window.addEventListener('touchstart', e => { tx = e.touches[0].clientX; }, {passive:true});
  window.addEventListener('touchend', e => {
    if (tx === null || view().classList.contains('hidden')) return;
    const dx = e.changedTouches[0].clientX - tx; tx = null;
    if (Math.abs(dx) > 60) stShift(dx < 0 ? 1 : -1);
  }, {passive:true});
})();
// ---- AI read: only on request, cached by the app -------------------------
let aiSeq = 0;
function aiBox() { return document.getElementById(stMode === 'day' ? 'st-ai-day' : 'st-ai-period'); }
async function aiReset() {
  ['st-ai-day','st-ai-period'].forEach(id => document.getElementById(id).classList.add('hidden'));
  const seq = ++aiSeq, d = storyDate, mode = stMode;
  let r;
  try { r = await api('/api/story/ai?date=' + d + '&period=' + mode); } catch (e) { return; }
  if (seq !== aiSeq) return;
  const box = aiBox();
  if (r.answer) { aiShow(r.answer, true); return; }
  box.classList.remove('hidden');
  if (!r.ready) {
    // Off: say so where you'd look for it, with the one click that fixes it.
    box.innerHTML = '<div class="ai-ask"><div><b>✨ AI read</b><div class="hint">' +
      (r.configured ? 'Off. Turn it on to get an AI read of this ' + (mode === 'day' ? 'day' : mode) + ' using ' + esc(r.model) + '.'
                    : 'Get an AI read of this ' + (mode === 'day' ? 'day' : mode) + ' from a local model (LM Studio, Ollama) or any OpenAI-compatible service.') +
      '</div></div>' +
      (r.configured ? '<button class="btn" onclick="aiTurnOn()">Turn on</button>'
                    : '<button class="btn ghost" onclick="show(\'settings\');document.getElementById(\'set-ai\').scrollIntoView({block:\'center\'})">Set up</button>') +
      '</div>';
    return;
  }
  box.innerHTML = '<div class="ai-ask"><div><b>✨ AI read</b><div class="hint">One short request with this ' +
    (mode === 'day' ? 'day' : mode) + '’s summary — kept afterwards, so it’s paid for once.</div></div>' +
    '<button class="btn" onclick="aiAsk(false)">Ask AI</button></div>';
}
async function aiTurnOn() {
  await api('/api/settings', {method:'POST', body: JSON.stringify({ai_enabled: true})});
  aiReset();
}
async function aiAsk(force) {
  const box = aiBox(), seq = ++aiSeq;
  box.classList.remove('hidden');
  box.innerHTML = '<div class="ai-ask"><div><b>✨ AI read</b><div class="hint">Thinking…</div></div></div>';
  let r;
  try { r = await api('/api/story/ai', {method:'POST', body: JSON.stringify({date: storyDate, period: stMode, force})}); }
  catch (e) { r = {error: 'Request failed.'}; }
  if (seq !== aiSeq) return;
  if (r.error) {
    box.innerHTML = '<div class="ai-ask"><div><b>✨ AI read</b><div class="hint">' + esc(r.error) + '</div></div>' +
      '<button class="btn ghost" onclick="aiAsk(false)">Try again</button></div>';
    return;
  }
  aiShow(r, r.cached);
}
function aiShow(a, cached) {
  const box = aiBox();
  box.classList.remove('hidden');
  const when = a.at ? new Date(a.at * 1000).toLocaleString([], {day:'numeric', month:'short', hour:'numeric', minute:'2-digit'}) : '';
  box.innerHTML = '<div class="row" style="justify-content:space-between;align-items:baseline">' +
    '<div class="k">✨ AI read</div>' +
    '<span class="hint">' + esc(a.model || '') + (when ? ' · ' + when : '') + (a.tokens ? ' · ' + a.tokens + ' tokens' : '') +
    ' <button class="btn ghost small" title="Ask again (uses credits)" onclick="aiAsk(true)">↻</button></span></div>' +
    (a.headline ? '<h3 class="ai-h">' + esc(a.headline) + '</h3>' : '') +
    '<ul class="st-ins">' + (a.insights || []).map(i => '<li><span>' + esc(i.icon) + '</span><span>' + esc(i.text) + '</span></li>').join('') + '</ul>' +
    (a.next ? '<div class="ai-next"><b>Next:</b> ' + esc(a.next) + '</div>' : '');
}

function renderDonut(cats, svgId, legendId) {
  const svg = document.getElementById(svgId || 'donut');
  const legend = document.getElementById(legendId || 'donut-legend');
  // Accept either [{category,total}] (from the API) or {name: seconds}.
  let pairs;
  if (Array.isArray(cats)) {
    pairs = cats.map(r => [r.category || 'Other', +r.total || 0]);
  } else {
    pairs = Object.entries(cats).map(([k, v]) => [k, +v || 0]);
  }
  const entries = pairs.filter(([k]) => k !== 'Idle').sort((a,b) => b[1]-a[1]);
  const total = entries.reduce((s,[,v]) => s+v, 0);
  if (!total) { svg.innerHTML = '<circle cx="100" cy="100" r="70" fill="none" stroke="#1d2029" stroke-width="26"/>'; legend.innerHTML = '<span class="empty">no data</span>'; return; }
  const C = 2 * Math.PI * 70;
  let offset = 0, paths = '';
  entries.forEach(([name, val], i) => {
    const frac = val/total, len = frac * C;
    paths += '<circle cx="100" cy="100" r="70" fill="none" stroke="' + catColor(name,i) + '" stroke-width="26" ' +
      'stroke-dasharray="' + len + ' ' + (C-len) + '" stroke-dashoffset="' + (-offset) + '" transform="rotate(-90 100 100)"></circle>';
    offset += len;
  });
  svg.innerHTML = paths;
  legend.innerHTML = entries.map(([name,val],i) =>
    '<div class="li"><span class="sw" style="background:' + catColor(name,i) + '"></span>' +
    esc(name) + '<span class="lt">' + fmtDur(val) + '</span></div>').join('');
}

function jsAttr(s) {
  return (s || '').replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/"/g, '&quot;');
}
// `from`/`to` are the row's own span: tapping a chip means "this stretch of my
// day was Study", and a row holds every tab visited in that app plus any
// fullscreen stretch macOS reported without a title. Sending the span moves all
// of those minutes together, instead of only the tab on show.
function catChips(app, title, current, from, to) {
  if (!title && !app) return '';
  const t = jsAttr(title);
  const a = jsAttr(app);
  const f = +from || 0, e = +to || 0;
  return '<span class="catpick">' + CATEGORIES.map(c =>
    '<button class="' + (c === current ? 'on' : '') + '" title="Count this whole row as ' + c + '" ' +
    'onclick="tagTitle(\'' + a + '\',\'' + t + '\',\'' + c + '\',' + f + ',' + e + ')">' + c + '</button>').join('') + '</span>';
}

async function tagTitle(app, title, cat, from, to) {
  const body = {app:app, title:title, category:cat};
  if (from && to && to > from) { body.from = from; body.to = to; }
  await api('/api/categorize', {method:'POST', body: JSON.stringify(body)});
  loadToday();
}

function shiftDay(n) {
  const el = document.getElementById('daypick');
  const d = new Date(el.value || todayStr());
  d.setDate(d.getDate() + n);
  el.value = todayStr(d);
  loadToday();
}

function mtTab(t) {
  ['asks', 'notes'].forEach(x => {
    document.getElementById('mt-tab-' + x).classList.toggle('active', x === t);
    document.getElementById(x + '-box').classList.toggle('hidden', x !== t);
  });
}
const mtWhen = ts => new Date(ts * 1000).toLocaleString([], {weekday:'short', hour:'numeric', minute:'2-digit'});
async function loadAsks() {
  const [a, n] = await Promise.all([api('/api/mitthu/asks').catch(() => ({rows: []})), api('/api/mitthu/notes').catch(() => ({rows: []}))]);
  document.getElementById('mt-tab-asks').textContent = '💬 Asked · ' + a.rows.length;
  document.getElementById('mt-tab-notes').textContent = '🔔 Notifications · ' + n.rows.length;
  document.getElementById('asks-box').innerHTML = a.rows.length ? a.rows.slice(0, 10).map(x =>
    '<div class="mt-row"><div class="mt-top"><b>' + esc((x.title || '').replace(/^You asked: /, '')) + '</b><span class="hint">' + mtWhen(x.ts) + '</span></div>' +
    (x.said ? '<div class="mt-text">' + esc(x.said) + '</div>' : '<div class="mt-text ask-err">No answer — ' + esc(x.error || 'the model didn’t reply') + '</div>') + '</div>').join('')
    : '<p class="hint">Double-click the parrot to ask anything — answers land here too.</p>';
  const icon = {said:'💡', reminder:'⏰', smart:'✨', review:'⏰', new:'📥', round:'🌙', recap:'🏆', question:'❓'};
  document.getElementById('notes-box').innerHTML = n.rows.length ? n.rows.map(x =>
    '<div class="mt-row mt-note"><span class="mt-ic">' + (/^\p{Extended_Pictographic}/u.test(x.said) ? '' : (icon[x.kind] || '🦜')) + '</span><div class="mt-text">' + esc(x.said) + '</div><span class="hint">' + mtWhen(x.ts) + '</span></div>').join('')
    : '<p class="hint">Nothing shown yet.</p>';
}
async function loadToday() {
  loadAsks();
  const el = document.getElementById('daypick');
  if (!el.value) el.value = todayStr();
  document.getElementById('digest-box').classList.add('hidden');
  try {
    const o = await api('/api/overview?date=' + el.value);
    document.getElementById('stat-active').textContent = fmtDur(o.active_secs);
    document.getElementById('stat-idle').textContent = fmtDur(o.idle_secs);
    document.getElementById('stat-events').textContent = o.event_count;

    const totalFocusable = o.focus_secs + o.multitask_secs;
    const pct = totalFocusable > 0 ? Math.round(100 * o.focus_secs / totalFocusable) : 0;
    document.getElementById('stat-focus').textContent = pct + '%';
    document.getElementById('stat-focus-sub').textContent =
      'Focus: ' + fmtDur(o.focus_secs) + ' | Multitask: ' + fmtDur(o.multitask_secs);

    renderDonut(o.categories || {});

    const apps = document.getElementById('top-apps');
    if (o.top_apps.length) {
      const max = o.top_apps[0].total;
      apps.innerHTML = o.top_apps.map(a =>
        '<div class="bar-row"><div class="name">' + esc(a.app) + '</div>' +
        '<div class="bar"><div style="width:' + Math.max(2, 100*a.total/max) + '%"></div></div>' +
        '<div class="time">' + fmtDur(a.total) + '</div></div>').join('');
    } else apps.innerHTML = '<div class="empty">no data yet</div>';

    lastSessions = o.sessions || [];
    renderTimeline();
  } catch(e) { console.error(e); }
}

let lastSessions = [];
let timelineSort = 'desc'; // 'desc' = newest first

function renderTimeline() {
  const tl = document.getElementById('timeline');
  const btn = document.getElementById('sortbtn');
  if (btn) btn.textContent = timelineSort === 'desc' ? 'Newest first ↓' : 'Oldest first ↑';
  if (!lastSessions.length) { tl.innerHTML = '<div class="empty">no activity logged for this day</div>'; return; }
  const arr = lastSessions.slice().sort((a, b) =>
    timelineSort === 'desc' ? b.ts_start - a.ts_start : a.ts_start - b.ts_start);
  tl.innerHTML = arr.map(s => {
    // The session shows the tab that held the most time; every switched-to
    // title stays visible in the hover tooltip.
    const tabs = s.titles || [];
    const tabHint = tabs.length > 1 ? ' <span class="hint">· ' + tabs.length + ' tabs</span>' : '';
    const tip = tabs.length > 1 ? ' title="' + esc(tabs.join('\n')).replace(/"/g, '&quot;') + '"' : '';
    return '<div class="sess' + (s.is_idle ? ' idle' : '') + '">' +
    '<span class="t">' + fmtTime(s.ts_start) + '–' + fmtTime(s.ts_end) + '</span>' +
    '<span class="app">' + esc(s.app) + '</span>' +
    '<span class="title"' + tip + '>' + esc(s.title) + tabHint + mixedHint(s) + '</span>' +
    '<span class="dur">' + fmtDur(s.duration) + '</span>' +
    (s.is_idle ? '' : catChips(s.app, s.title, s.category, s.ts_start, s.ts_end)) + '</div>';
  }).join('');
}

// A row whose minutes are split between buckets says so, and hovering breaks it
// down. The chip shows where most of the row sits; without this a part-Study
// row looked wholly Study while the donut counted the rest elsewhere.
function mixedHint(s) {
  const cs = s.category_secs || {};
  const names = Object.keys(cs).filter(k => cs[k] > 0);
  if (names.length < 2) return '';
  if ((cs[s.category] || 0) >= s.duration * 0.98) return '';
  const detail = names.sort((a, b) => cs[b] - cs[a]).map(k => k + ' ' + fmtDur(cs[k])).join('\n');
  return ' <span class="hint" title="' + esc(detail).replace(/"/g, '&quot;') + '">· mixed</span>';
}

function toggleSort() {
  timelineSort = timelineSort === 'desc' ? 'asc' : 'desc';
  renderTimeline();
}

async function loadRules() {
  const r = await api('/api/rules');
  CATEGORIES = r.categories && r.categories.length ? r.categories : CATEGORIES;
  document.getElementById('cat-list').innerHTML = CATEGORIES.map(c => '<option value="' + esc(c) + '">').join('');
  const box = document.getElementById('rules-table');
  if (!r.rules.length) { box.innerHTML = '<div class="empty">no rules yet</div>'; return; }
  box.innerHTML = '<table class="rules"><thead><tr><th>Application</th><th>Title contains</th><th>Category / topic</th><th style="text-align:right">Action</th></tr></thead><tbody>' +
    r.rules.map(x =>
      '<tr><td><b>' + (x.app ? esc(x.app) : '<span class="any">Any</span>') + '</b></td>' +
      '<td>' + (x.title_pattern ? esc(x.title_pattern) : '<span class="any">Any</span>') + '</td>' +
      '<td><span class="chip" style="color:' + catColor(x.category) + '">' + esc(x.category) + '</span></td>' +
      '<td style="text-align:right"><button class="del" onclick="delRule(' + x.id + ')">Delete</button></td></tr>').join('') +
    '</tbody></table>';
}

async function addRule() {
  const app = document.getElementById('rule-app').value.trim();
  const title = document.getElementById('rule-title').value.trim();
  const cat = document.getElementById('rule-cat').value.trim();
  if (!cat || (!app && !title)) { alert('Enter a category and at least an app or title.'); return; }
  const backfill = document.getElementById('rule-backfill').checked;
  if (backfill && !confirm('Re-label every past day matching this rule as "' + cat + '"?\n\nDeleting the rule afterwards will not undo it.')) return;
  const r = await api('/api/rules', {method:'POST',
    body: JSON.stringify({app:app, title_pattern:title, category:cat, backfill:backfill})});
  document.getElementById('rule-app').value = '';
  document.getElementById('rule-title').value = '';
  document.getElementById('rule-cat').value = '';
  document.getElementById('rule-backfill').checked = false;
  const n = (r && r.retagged) || 0;
  document.getElementById('rule-msg').textContent = backfill
    ? 'Rule saved — ' + n + ' recorded event' + (n === 1 ? '' : 's') + ' re-labelled ' + cat + '.'
    : 'Rule saved — it tags activity from now on. Days already recorded are unchanged.';
  loadRules();
}

async function delRule(id) {
  if (!confirm('Delete this rule? New activity stops matching it. Days already recorded keep the labels they were given — deleting a rule never changes the past.')) return;
  await api('/api/rules/delete', {method:'POST', body: JSON.stringify({id:id})});
  document.getElementById('rule-msg').textContent = 'Rule deleted — past days are untouched.';
  loadRules();
}

async function loadDigest() {
  const el = document.getElementById('daypick');
  const d = await api('/api/digest?date=' + (el.value || todayStr()));
  document.getElementById('digest-text').textContent = d.text;
  document.getElementById('digest-box').classList.remove('hidden');
}

function deltaDur(s) { return (s >= 0 ? '+' : '-') + fmtDur(Math.abs(s)); }

async function loadTrends() {
  const days = parseInt(document.getElementById('range').value) || 7;
  const label = days <= 7 ? 'Weekly' : (days <= 31 ? 'Monthly' : '3-month');
  document.getElementById('t-active-k').textContent = label + ' active time';
  document.getElementById('t-focus-k').textContent = label + ' focus score';
  document.getElementById('t-idle-k').textContent = label + ' idle time';
  let r;
  try { r = await api('/api/report?days=' + days); } catch(e) { return; }
  const T = r.totals, P = r.prior;
  document.getElementById('t-active').textContent = fmtDur(T.active);
  document.getElementById('t-idle').textContent = fmtDur(T.idle);
  const fs = (T.focus + T.multitask) > 0 ? Math.round(100 * T.focus / (T.focus + T.multitask)) : 0;
  const pfs = (P.focus + P.multitask) > 0 ? Math.round(100 * P.focus / (P.focus + P.multitask)) : 0;
  document.getElementById('t-focus').textContent = fs + '%';
  document.getElementById('t-active-d').textContent = deltaDur(T.active - P.active) + ' vs last period';
  document.getElementById('t-idle-d').textContent = deltaDur(T.idle - P.idle) + ' vs last period';
  document.getElementById('t-focus-d').textContent = ((fs - pfs) >= 0 ? '+' : '') + (fs - pfs) + '% vs last period';
  document.getElementById('chart-line').innerHTML = svgLine(r.daily);
  document.getElementById('chart-bars').innerHTML = svgBars(r.daily);
  renderDonut(r.categories, 'donut2', 'donut-legend2');
}

function svgLine(daily) {
  const W = 600, H = 200, pL = 30, pR = 12, pT = 12, pB = 24, n = daily.length;
  if (!n) return '<div class="empty">no data</div>';
  const xOf = (i) => pL + (n <= 1 ? (W - pL - pR) / 2 : (W - pL - pR) * i / (n - 1));
  const yOf = (pct) => pT + (H - pT - pB) * (1 - pct / 100);
  let grid = '';
  [0, 25, 50, 75, 100].forEach(gy => {
    const y = yOf(gy);
    grid += '<line x1="' + pL + '" y1="' + y + '" x2="' + (W - pR) + '" y2="' + y + '" stroke="#262a36"/>' +
            '<text x="' + (pL - 6) + '" y="' + (y + 3) + '" fill="#8a90a3" font-size="9" text-anchor="end">' + gy + '</text>';
  });
  const pts = daily.map((d, i) => {
    const tot = d.focus + d.multitask;
    const pct = tot > 0 ? 100 * d.focus / tot : 0;
    return [xOf(i), yOf(pct)];
  });
  const poly = pts.map(p => p[0].toFixed(1) + ',' + p[1].toFixed(1)).join(' ');
  const dots = pts.map(p => '<circle cx="' + p[0].toFixed(1) + '" cy="' + p[1].toFixed(1) + '" r="3" fill="#4fd1a5"/>').join('');
  const step = Math.ceil(n / 7);
  const xl = daily.map((d, i) => i % step === 0
    ? '<text x="' + xOf(i).toFixed(1) + '" y="' + (H - 8) + '" fill="#8a90a3" font-size="9" text-anchor="middle">' + d.date.slice(5) + '</text>' : '').join('');
  return '<svg viewBox="0 0 ' + W + ' ' + H + '" width="100%">' + grid +
         '<polyline points="' + poly + '" fill="none" stroke="#4fd1a5" stroke-width="2"/>' + dots + xl + '</svg>';
}

function svgBars(daily) {
  const W = 600, H = 220, pL = 34, pR = 12, pT = 12, pB = 24, n = daily.length;
  if (!n) return '<div class="empty">no data</div>';
  const maxMin = Math.max(1, ...daily.map(d => Math.max(d.active, d.idle) / 60));
  const band = (W - pL - pR) / n;
  const bw = Math.max(3, Math.min(14, band / 2 - 2));
  const hOf = (min) => (H - pT - pB) * (min / maxMin);
  let grid = '';
  for (let k = 0; k <= 4; k++) {
    const v = maxMin * k / 4, y = pT + (H - pT - pB) * (1 - k / 4);
    grid += '<line x1="' + pL + '" y1="' + y + '" x2="' + (W - pR) + '" y2="' + y + '" stroke="#262a36"/>' +
            '<text x="' + (pL - 6) + '" y="' + (y + 3) + '" fill="#8a90a3" font-size="9" text-anchor="end">' + Math.round(v) + '</text>';
  }
  let bars = '';
  daily.forEach((d, i) => {
    const cx = pL + band * i + band / 2;
    const ah = hOf(d.active / 60), wh = hOf(d.idle / 60);
    bars += '<rect x="' + (cx - bw - 1).toFixed(1) + '" y="' + (H - pB - ah).toFixed(1) + '" width="' + bw.toFixed(1) + '" height="' + ah.toFixed(1) + '" fill="#5b8def" rx="1"/>';
    bars += '<rect x="' + (cx + 1).toFixed(1) + '" y="' + (H - pB - wh).toFixed(1) + '" width="' + bw.toFixed(1) + '" height="' + wh.toFixed(1) + '" fill="#4a4f5e" rx="1"/>';
  });
  const step = Math.ceil(n / 7);
  const xl = daily.map((d, i) => i % step === 0
    ? '<text x="' + (pL + band * i + band / 2).toFixed(1) + '" y="' + (H - 8) + '" fill="#8a90a3" font-size="9" text-anchor="middle">' + d.date.slice(5) + '</text>' : '').join('');
  return '<svg viewBox="0 0 ' + W + ' ' + H + '" width="100%">' + grid + bars + xl + '</svg>';
}

async function doSearch() {
  const q = document.getElementById('q').value.trim();
  if (!q) return;
  let url = '/api/search?q=' + encodeURIComponent(q);
  const f = document.getElementById('q-from').value, t = document.getElementById('q-to').value;
  if (f) url += '&from=' + (new Date(f).getTime()/1000);
  if (t) url += '&to=' + (new Date(t).getTime()/1000 + 86400);
  const box = document.getElementById('results');
  box.innerHTML = '<div class="empty">searching…</div>';
  try {
    const r = await api(url);
    if (!r.results.length) { box.innerHTML = '<div class="empty">no matches</div>'; return; }
    box.innerHTML = r.results.map(x =>
      '<div class="result"><div class="meta"><b>' + esc(x.app) + '</b> · ' + esc(x.title) +
      ' · ' + fmtDate(x.ts) + (x.url ? ' · <a style="color:var(--accent)" href="' + esc(x.url) + '" target="_blank">link</a>' : '') + '</div>' +
      '<div class="snippet">' + esc(x.snippet) + '</div></div>').join('');
  } catch(e) { box.innerHTML = '<div class="empty">search failed</div>'; }
}

let lastBrain = {facts: [], reminders: []};
let editingNote = null;   // fact id whose note is being edited
let editingDue = null;    // fact id whose due date is being corrected

async function loadBrain() {
  lastBrain = await api('/api/brain');
  renderBrain();
  if (document.getElementById('br-days').style.display !== 'none') loadDays();
}

// Brain → Days: what the AI noted, hour by hour.
function brTab(t) {
  document.getElementById('br-items').style.display = t === 'items' ? '' : 'none';
  document.getElementById('br-days').style.display = t === 'days' ? '' : 'none';
  document.getElementById('brt-items').classList.toggle('on', t === 'items');
  document.getElementById('brt-days').classList.toggle('on', t === 'days');
  if (t === 'days') loadDays();
}
const dyIcon = {study: '📚', work: '💼', fun: '🎬', other: '📌'};
async function loadDays(day) {
  const r = await api('/api/mitthu/days' + (day ? '?day=' + day : ''));
  const fmtDay = d => new Date(d + 'T12:00').toLocaleDateString([], {weekday:'short', day:'numeric', month:'short'});
  const today = new Date().toLocaleDateString('en-CA');
  document.getElementById('dy-title').textContent = r.day === today ? 'Today' : fmtDay(r.day);
  document.getElementById('dy-until').textContent = r.until ? '· read up to ' + new Date(r.until * 1000).toLocaleString([], {weekday:'short', hour:'numeric', minute:'2-digit'}) : '';
  const pick = document.getElementById('dy-pick'), days = r.days.map(x => x.d);
  if (!days.includes(today)) days.unshift(today);
  pick.innerHTML = days.map(d => '<option value="' + d + '">' + (d === today ? 'Today' : fmtDay(d)) + (r.days.find(x => x.d === d) ? ' · ' + r.days.find(x => x.d === d).n : '') + '</option>').join('');
  pick.value = r.day;
  dyContext(r);
  const box = document.getElementById('dy-list');
  if (!r.notes.length) { box.innerHTML = '<div class="empty">No notes yet for this day — they come with each screen read (Settings → 🦜 Pet → AI → 📝 Screen reads).</div>'; return; }
  const hour = ts => new Date(ts * 1000).toLocaleTimeString([], {hour:'numeric'});
  let html = '', last = '';
  for (const n of r.notes) {
    const h = hour(n.start_ts) + '–' + hour(n.end_ts);
    if (h !== last) { html += '<div class="dy-hour">' + h + '</div>'; last = h; }
    const mins = Math.round((n.secs || 0) / 60);
    html += '<div class="dy-card"><div class="dy-top"><b>' + (dyIcon[n.kind] || '📌') + ' ' + mtEsc(n.title) + '</b>' +
      (mins ? '<span class="hint">' + mins + ' min</span>' : '') + '</div>' +
      '<div class="dy-sum">' + mtEsc(n.summary) + '</div>' +
      '<div class="hint">' + [n.tags, n.apps].filter(Boolean).map(mtEsc).join(' · ') +
      (n.url ? ' · <a href="' + mtEsc(n.url) + '" target="_blank">open ↗</a>' : '') + '</div></div>';
  }
  box.innerHTML = html;
}
let dyLast = null, dyWhich = 'context';
function dyContext(r) { dyLast = r; dyFile(dyWhich); }
function dyFile(w) {
  dyWhich = w; const r = dyLast || {};
  document.querySelectorAll('#br-days .mt-tab[data-f]').forEach(b => b.classList.toggle('on', b.dataset.f === w));
  document.getElementById('dy-path').textContent = (w === 'week' ? r.weekPath : w === 'month' ? r.monthPath : r.contextPath) || '';
  document.getElementById('dy-ctx').textContent = (w === 'week' ? r.week : w === 'month' ? r.month : r.context) || '(written at the next read)';
}

// Brain: sort, filter by type, and remove many at once.
let brSort = 'smart', brKind = '';
const brKinds = [['', 'All'], ['deadline', '⏰ Deadlines'], ['bill', '💳 Bills'], ['meeting', '📅 Meetings'], ['task', '✅ Tasks'], ['watched', '🎬 Videos'], ['review', '❓ Unsure'], ['other', '📌 Other']];
function brMatch(f, k) {
  if (!k) return true;
  if (k === 'review') return !!f.needs_review;
  if (k === 'other') return !['deadline','bill','meeting','task','watched'].includes(f.kind);
  return f.kind === k;
}
function brShown() {
  const now = Date.now() / 1000;
  const list = lastBrain.facts.filter(f => brMatch(f, brKind));
  const due = f => f.due_ts || 9e12;
  const smartGroup = f => f.kind === 'watched' ? 5 : f.needs_review ? 2 : !f.due_ts ? 4 : f.due_ts < now ? 0 : f.due_ts < now + 7 * 86400 ? 1 : 3;
  const sorters = {
    smart: (a, b) => smartGroup(a) - smartGroup(b) || ([0,1,2,3].includes(smartGroup(a)) ? due(a) - due(b) : (b.created_ts || 0) - (a.created_ts || 0)),
    due: (a, b) => due(a) - due(b),
    new: (a, b) => (b.created_ts || 0) - (a.created_ts || 0),
    old: (a, b) => (a.created_ts || 0) - (b.created_ts || 0),
    kind: (a, b) => String(a.kind).localeCompare(String(b.kind)) || due(a) - due(b)
  };
  return list.sort(sorters[brSort] || sorters.smart);
}
async function brRemove(sel) {
  const v = sel.value; sel.value = '';
  if (!v) return;
  const shown = brShown(), pick = v === 'all' ? shown : shown.slice(0, +v);
  if (!pick.length) return;
  const what = brKinds.find(k => k[0] === brKind)[1].replace(/^\S+ /, '').toLowerCase();
  if (!confirm('Remove ' + (v === 'all' ? 'all ' + pick.length : 'the top ' + pick.length) + (brKind ? ' ' + what : '') + ' item' + (pick.length === 1 ? '' : 's') + ' from Brain, in the order shown? Their reminders stop.')) return;
  await api('/api/fact', {method:'POST', body: JSON.stringify({action:'dismiss_many', ids: pick.map(f => f.id)})});
  loadBrain();
}

function renderBrain() {
  const b = lastBrain;
  const facts = document.getElementById('facts');
  const now = Date.now()/1000;
  const shown = brShown();
  document.getElementById('br-count').textContent = '· ' + shown.length + (brKind ? ' of ' + b.facts.length : '');
  document.getElementById('br-chips').innerHTML = brKinds.map(([k, t]) => {
    const n = b.facts.filter(f => brMatch(f, k)).length;
    return (k && !n) ? '' : '<button class="pt-chip' + (brKind === k ? ' active' : '') + '" onclick="brKind=\'' + k + '\';renderBrain()">' + t + ' <span class="hint">' + n + '</span></button>';
  }).join('');
  if (shown.length) {
    facts.innerHTML = shown.map(f => {
      const due = f.due_ts ? '<span class="due' + (f.due_ts < now ? ' over' : '') + '">due ' + fmtDate(f.due_ts) + '</span>' : '';
      // A date the extractor wasn't sure of — say so instead of quietly
      // scheduling the wrong nudge.
      const review = f.needs_review ? '<span class="pill" style="color:var(--danger)" title="MitthuAI was not certain of this date — check it against the source">check date</span>' : '';
      const dueBtn = (f.kind !== 'watched')
        ? '<button class="btn small ghost" title="Fix the date" onclick="editDue(' + f.id + ')">📅</button>' : '';
      // Hand this one item to the on-device model to re-read its source line.
      const fixBtn = (f.kind !== 'watched' && MODEL_READY)
        ? '<button class="btn small ghost" title="Let the on-device model re-read this item" onclick="modelFix(' + f.id + ')">✨</button>' : '';
      const revBtn = f.kind === 'watched' ? '<button class="btn small ghost" onclick="factAction(' + f.id + ',\'revise\')">revise</button>' : '';
      // Second line: your own note plus when this was captured — between them
      // they answer "which video was this?" months later.
      let second;
      if (editingDue === f.id) {
        const d = f.due_ts ? new Date(f.due_ts*1000) : new Date();
        const pad = n => String(n).padStart(2,'0');
        const dv = d.getFullYear() + '-' + pad(d.getMonth()+1) + '-' + pad(d.getDate());
        const tv = pad(d.getHours()) + ':' + pad(d.getMinutes());
        second = '<span class="noteedit">' +
          '<input type="date" id="due-date-' + f.id + '" value="' + dv + '" style="max-width:160px">' +
          '<input type="time" id="due-time-' + f.id + '" lang="en-US" value="' + tv + '" style="max-width:140px">' +
          '<button class="btn small" onclick="saveDue(' + f.id + ')">Save date</button>' +
          '<button class="btn small ghost" onclick="editingDue=null;renderBrain()">Cancel</button></span>';
      } else if (editingNote === f.id) {
        second = '<span class="noteedit">' +
          '<input type="text" id="note-input-' + f.id + '" value="' + esc(f.note || '').replace(/"/g, '&quot;') + '" ' +
          'placeholder="e.g. Week 3 — Fourier series, phase shift part" ' +
          'onkeydown="noteKey(event,' + f.id + ')">' +
          '<button class="btn small" onclick="saveNote(' + f.id + ')">Save</button>' +
          '<button class="btn small ghost" onclick="editingNote=null;renderBrain()">Cancel</button></span>';
      } else {
        const parts = [];
        if (f.note) parts.push('<span class="note">' + esc(f.note) + '</span>');
        if (f.created_ts) parts.push((f.kind === 'watched' ? 'watched ' : 'seen ') + fmtDate(f.created_ts));
        // Where it was seen — "Telegram: Siddharth sir PW", "Safari: Inbox" —
        // so an item makes sense days later.
        if (f.kind !== 'watched' && f.source) parts.push('in ' + esc(f.source.replace(/[\u200e\u2068\u2069]/g, '').slice(0, 60)));
        if (f.kind === 'watched' && f.watch_secs >= 30) parts.push(fmtDur(f.watch_secs) + ' total');
        second = parts.length ? '<span class="sub">' + parts.join(' · ') + '</span>' : '';
      }
      const noteBtn = editingNote === f.id ? '' :
        '<button class="btn small ghost" title="Add a note so you remember what this was" ' +
        'onclick="editNote(' + f.id + ')">✎ ' + (f.note ? 'edit note' : 'note') + '</button>';
      // Watched videos say which kind they are: study ones are on the
      // revision ladder, everything else was just watched.
      const kindPill = f.kind === 'watched'
        ? (f.ladder ? '<span class="pill watched" title="Study material — on the 1/3/7/14/30-day revision ladder">📚 study</span>'
                    : '<span class="pill" style="color:var(--dim)" title="Not study material — no revision reminders. Tap revise to add them.">🎬 watched</span>')
        : '<span class="pill ' + esc(f.kind) + '">' + esc(f.kind) + '</span>';
      return '<div class="fact">' + kindPill +
        '<span class="title">' + linkTitle(f.title, f.url || f.detail) + second + '</span>' + review + due + dueBtn + fixBtn + noteBtn + revBtn +
        '<button class="btn small" onclick="factAction(' + f.id + ',\'complete\')">done</button>' +
        '<button class="btn small ghost" onclick="factAction(' + f.id + ',\'dismiss\')">✕</button></div>';
    }).join('');
  } else facts.innerHTML = '<div class="empty">nothing here yet — bills and deadlines you see on screen appear automatically</div>';

  const rem = document.getElementById('reminders');
  if (b.reminders.length) {
    rem.innerHTML = b.reminders.map(r =>
      '<div class="fact"><span class="pill ' + esc(r.kind) + '">' + esc(r.kind) + '</span>' +
      '<span class="title">' + esc(r.title) + (r.remaining > 1 ? ' <span class="hint">(' + r.remaining + ' scheduled)</span>' : '') +
      (r.note ? '<span class="sub"><span class="note">' + esc(r.note) + '</span></span>' : '') + '</span>' +
      '<span class="due">next ' + fmtDate(r.fire_ts) + '</span></div>').join('');
  } else rem.innerHTML = '<div class="empty">no reminders scheduled</div>';
}

let MODEL_READY = false;   // set from /api/status; gates the ✨ button

async function modelFix(id) {
  const r = await api('/api/fact', {method:'POST', body: JSON.stringify({action:'model_fix', id:id})});
  if (r && r.ok === false) { alert(r.error || 'could not run the on-device model'); return; }
  // The model answers on its own schedule; give it a moment, then refresh.
  setTimeout(loadBrain, 2500);
}

function editDue(id) {
  editingDue = id; editingNote = null;
  renderBrain();
}

async function saveDue(id) {
  const d = document.getElementById('due-date-' + id).value;
  const t = document.getElementById('due-time-' + id).value || '09:00';
  const body = {action:'due', id:id};
  if (d) body.due_ts = new Date(d + 'T' + t).getTime()/1000;
  await api('/api/fact', {method:'POST', body: JSON.stringify(body)});
  editingDue = null;
  loadBrain();
}

function editNote(id) {
  editingNote = id; editingDue = null;
  renderBrain();
  const el = document.getElementById('note-input-' + id);
  if (el) { el.focus(); el.select(); }
}

function noteKey(e, id) {
  if (e.key === 'Enter') saveNote(id);
  if (e.key === 'Escape') { editingNote = null; renderBrain(); }
}

async function saveNote(id) {
  const el = document.getElementById('note-input-' + id);
  const note = el ? el.value.trim() : '';
  await api('/api/fact', {method:'POST', body: JSON.stringify({action:'note', id:id, note:note})});
  editingNote = null;
  loadBrain();
}

async function factAction(id, action) {
  await api('/api/fact', {method:'POST', body: JSON.stringify({action:action, id:id})});
  loadBrain();
}

async function createFact() {
  const title = document.getElementById('new-title').value.trim();
  if (!title) return;
  const due = document.getElementById('new-due').value;
  const time = document.getElementById('new-time').value; // "HH:MM" or ""
  const body = {action:'create', title:title, note:document.getElementById('new-note').value.trim()};
  // Local date + chosen time (09:00 when no time picked).
  if (due) body.due_ts = new Date(due + 'T' + (time || '09:00')).getTime()/1000;
  await api('/api/fact', {method:'POST', body: JSON.stringify(body)});
  document.getElementById('new-title').value = '';
  document.getElementById('new-note').value = '';
  document.getElementById('new-time').value = '';
  loadBrain();
}

// ---------- History / revision calendar ----------
let histMode = 'week';          // 'week' | 'month' | '3mo'
let histAnchor = new Date();    // any date inside the displayed period
let histByDay = {};             // 'yyyy-mm-dd' -> [items]
let histSelDay = null;
const HIST_COLORS = {watched:'#22d3ee', done:'#4fd1a5', missed:'#ff6b6b', due:'#ffb454', upcoming:'#7c6cff', closed:'#5b6274'};
const HIST_LABELS = {watched:'watched', done:'revised', missed:'missed', due:'due today', upcoming:'upcoming', closed:'closed early'};
const MONTH_NAMES = ['January','February','March','April','May','June','July','August','September','October','November','December'];
const DOW = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];

function histColor(it) { return HIST_COLORS[it.status] || '#5b6274'; }
function histIcon(it) {
  if (it.type === 'watched') return '🎬';
  if (it.type === 'revision') return '🔁';
  return it.kind === 'bill' ? '💸' : (it.kind === 'deadline' ? '⏰' : '📝');
}
// 'done' reads as 'revised' only for revision steps; tasks read as 'done'.
function histStatusLabel(it) {
  if (it.status === 'done' && it.type !== 'revision') return 'done';
  return HIST_LABELS[it.status] || it.status;
}

function setHistMode(m) {
  histMode = m; histSelDay = null;
  document.querySelectorAll('#hist-seg button').forEach(b => b.classList.toggle('on', b.dataset.m === m));
  loadHistory();
}
function histShift(n) {
  const a = new Date(histAnchor);
  if (histMode === 'week') a.setDate(a.getDate() + 7 * n);
  else if (histMode === 'month') a.setMonth(a.getMonth() + n, 1);
  else a.setMonth(a.getMonth() + 3 * n, 1);
  histAnchor = a; histSelDay = null;
  loadHistory();
}
function histToday() { histAnchor = new Date(); histSelDay = null; loadHistory(); }

function startOfWeek(d) {
  const x = new Date(d.getFullYear(), d.getMonth(), d.getDate());
  x.setDate(x.getDate() - (x.getDay() + 6) % 7); // Monday start
  return x;
}
function histRange() {
  const a = histAnchor;
  if (histMode === 'week') { const s = startOfWeek(a); return [s, new Date(s.getFullYear(), s.getMonth(), s.getDate() + 7)]; }
  if (histMode === 'month') return [new Date(a.getFullYear(), a.getMonth(), 1), new Date(a.getFullYear(), a.getMonth() + 1, 1)];
  return [new Date(a.getFullYear(), a.getMonth() - 2, 1), new Date(a.getFullYear(), a.getMonth() + 1, 1)];
}
function fmtMD(d) { return d.toLocaleDateString(undefined, {month:'short', day:'numeric'}); }
function histLabel(s, e) {
  const last = new Date(e.getTime() - 86400000);
  if (histMode === 'week') return fmtMD(s) + ' – ' + fmtMD(last) + ', ' + last.getFullYear();
  if (histMode === 'month') return MONTH_NAMES[s.getMonth()] + ' ' + s.getFullYear();
  return MONTH_NAMES[s.getMonth()] + ' – ' + MONTH_NAMES[last.getMonth()] + ' ' + last.getFullYear();
}

let histMitthu = {};
const histMitthuIcon = {new:'📥', round:'🌙', ask:'💬', question:'❓', answer:'📝', choice:'✅', plan:'🗓', recap:'🏆', held:'🤫', scan:'🔎', smart:'✨', review:'🧠'};
function mitthuStepsHTML(k) {
  const steps = histMitthu[k] || [];
  if (!steps.length) return '';
  return '<div class="k" style="margin:16px 0 6px">🦜 Mitthu, step by step</div>' + steps.map(st =>
    '<div class="fact"><span class="hint" style="min-width:70px">' + fmtTime(st.ts) + '</span>' +
    '<span class="title">' + (histMitthuIcon[st.kind] || '•') + ' ' + esc(st.title || '') +
      (st.said && st.said !== st.title ? '<span class="sub">“' + esc(st.said) + '”</span>' : '') +
      (st.item ? '<span class="sub">about ' + linkTitle(st.item, st.url) + '</span>' : '') + '</span></div>').join('');
}
async function loadHistory() {
  const [s, e] = histRange();
  document.getElementById('hist-label').textContent = histLabel(s, e);
  const prevStart = new Date(s.getTime() - (e.getTime() - s.getTime()));
  let cur, prev;
  try {
    cur = await api('/api/history?from=' + s.getTime()/1000 + '&to=' + e.getTime()/1000);
    prev = await api('/api/history?from=' + prevStart.getTime()/1000 + '&to=' + s.getTime()/1000);
  } catch (err) { console.error(err); return; }
  histByDay = {}; histMitthu = {};
  (cur.mitthu || []).forEach(st => { const k = todayStr(new Date(st.ts * 1000)); (histMitthu[k] = histMitthu[k] || []).push(st); });
  (cur.items || []).forEach(it => {
    const k = todayStr(new Date(it.ts * 1000));
    (histByDay[k] = histByDay[k] || []).push(it);
  });
  renderHistCards(histStats(cur.items || []), histStats(prev.items || []));
  document.getElementById('hist-cmp-box').classList.toggle('hidden', histMode !== '3mo');
  renderClosed();
  redrawCal(s);
  if (histMode === '3mo') renderCmp(s);
  if (histSelDay) showDay(histSelDay);
  else document.getElementById('hist-day-box').classList.add('hidden');
}

function redrawCal(s) {
  s = s || histRange()[0];
  const cal = document.getElementById('hist-cal');
  if (histMode === 'week') cal.innerHTML = weekHTML(s);
  else if (histMode === 'month') cal.innerHTML = monthHTML(s.getFullYear(), s.getMonth(), false);
  else cal.innerHTML = threeMoHTML(s);
}

// A step that was closed early never happened and never will — it is there to
// explain a gap, not to fill the calendar. The days keep only what you actually
// did or still owe; the closed ones wait in the dropdown below.
function dayItems(k) { return (histByDay[k] || []).filter(it => it.status !== 'closed'); }

function renderClosed() {
  const all = [];
  Object.keys(histByDay).forEach(k => histByDay[k].forEach(it => {
    if (it.status === 'closed') all.push(it);
  }));
  all.sort((a, b) => a.ts - b.ts);
  const box = document.getElementById('hist-closed');
  box.classList.toggle('hidden', all.length === 0);
  if (!all.length) { box.open = false; return; }
  document.getElementById('hist-closed-n').textContent = '(' + all.length + ')';
  document.getElementById('hist-closed-items').innerHTML = all.map(it => {
    const k = todayStr(new Date(it.ts * 1000));
    return '<div class="fact" style="cursor:pointer" onclick="showDay(\'' + k + '\')">' +
      '<span class="hint" style="min-width:130px">' + esc(k) + ' ' + fmtTime(it.ts) + '</span>' +
      '<span class="title">' + histIcon(it) + ' ' + linkTitle(it.title, it.url) +
      ((it.type === 'revision' && it.interval_idx >= 0)
        ? ' <span class="hint">revision ' + (it.interval_idx + 1) + ' of 5</span>' : '') +
      (it.note ? '<span class="sub"><span class="note">' + esc(it.note) + '</span></span>' : '') +
      '</span></div>';
  }).join('');
}

function histStats(items) {
  const st = {watched:0, done:0, missed:0, due:0, upcoming:0};
  items.forEach(it => {
    if (it.type === 'watched') st.watched++;
    else if (it.type === 'revision' && st[it.status] !== undefined) st[it.status]++;
  });
  st.rate = (st.done + st.missed) > 0 ? Math.round(100 * st.done / (st.done + st.missed)) : null;
  return st;
}
function deltaN(a, b) { const d = a - b; return (d >= 0 ? '+' : '') + d; }
function renderHistCards(c, p) {
  document.getElementById('h-watched').textContent = c.watched;
  document.getElementById('h-watched-d').textContent = deltaN(c.watched, p.watched) + ' vs previous period';
  document.getElementById('h-done').textContent = c.done;
  document.getElementById('h-done-d').textContent = deltaN(c.done, p.done) + ' vs previous period';
  document.getElementById('h-missed').textContent = c.missed;
  document.getElementById('h-missed-d').textContent = deltaN(c.missed, p.missed) + ' vs previous period';
  document.getElementById('h-rate').textContent = c.rate === null ? '–' : c.rate + '%';
  document.getElementById('h-rate-d').textContent = (c.rate === null || p.rate === null)
    ? 'revisions done ÷ (done + missed)' : deltaN(c.rate, p.rate) + '% vs previous period';
}

function weekHTML(s) {
  const t = todayStr();
  let cols = '';
  for (let i = 0; i < 7; i++) {
    const d = new Date(s.getFullYear(), s.getMonth(), s.getDate() + i);
    const k = todayStr(d);
    const items = dayItems(k).slice().sort((a, b) => a.ts - b.ts);
    const chips = items.slice(0, 8).map(it =>
      '<div class="hchip"><i style="background:' + histColor(it) + '"></i><span>' + histIcon(it) + ' ' + linkTitle(it.title, it.url) + '</span></div>').join('') +
      (items.length > 8 ? '<div class="cal-more">+' + (items.length - 8) + ' more</div>' : '');
    cols += '<div class="wk-col' + (k === t ? ' today' : '') + (k === histSelDay ? ' sel' : '') + '" onclick="showDay(\'' + k + '\')">' +
      '<div class="dn">' + DOW[i] + ' ' + d.getDate() + '</div>' +
      (chips || '<div class="cal-more" style="opacity:.5">—</div>') + '</div>';
  }
  return '<div class="wk-grid">' + cols + '</div>';
}

function monthHTML(y, mo, mini) {
  const t = todayStr();
  const lead = (new Date(y, mo, 1).getDay() + 6) % 7;
  const nDays = new Date(y, mo + 1, 0).getDate();
  const head = DOW.map(w => '<div>' + (mini ? w[0] : w) + '</div>').join('');
  let cells = '';
  for (let i = 0; i < lead; i++) cells += mini ? '<div class="mini-cell blank"></div>' : '<div class="cal-cell blank"></div>';
  for (let d = 1; d <= nDays; d++) {
    const k = todayStr(new Date(y, mo, d));
    const items = dayItems(k);
    if (mini) {
      let bg = '';
      if (items.some(i => i.status === 'missed')) bg = HIST_COLORS.missed;
      else if (items.some(i => i.status === 'done')) bg = HIST_COLORS.done;
      else if (items.some(i => i.status === 'due')) bg = HIST_COLORS.due;
      else if (items.some(i => i.type === 'watched')) bg = HIST_COLORS.watched;
      else if (items.some(i => i.status === 'upcoming')) bg = HIST_COLORS.upcoming;
      cells += '<div class="mini-cell' + (k === t ? ' today' : '') + '" title="' + k + (items.length ? ' · ' + items.length + ' item' + (items.length > 1 ? 's' : '') : '') + '"' +
        (bg ? ' style="background:' + bg + '26;box-shadow:inset 0 -2px 0 ' + bg + '"' : '') +
        ' onclick="showDay(\'' + k + '\')">' + d + '</div>';
    } else {
      const dots = items.slice(0, 10).map(it => '<i style="background:' + histColor(it) + '" title="' + esc(histStatusLabel(it)) + '"></i>').join('');
      cells += '<div class="cal-cell' + (k === t ? ' today' : '') + (k === histSelDay ? ' sel' : '') + '" onclick="showDay(\'' + k + '\')">' +
        '<div class="dn">' + d + '</div><div class="cal-dots">' + dots + '</div>' +
        (items.length > 10 ? '<div class="cal-more">+' + (items.length - 10) + '</div>' : '') + '</div>';
    }
  }
  return '<div class="cal-head">' + head + '</div><div class="' + (mini ? 'mini-grid' : 'cal-grid') + '">' + cells + '</div>';
}

function threeMoHTML(s) {
  let out = '<div class="mini3">';
  for (let i = 0; i < 3; i++) {
    const d = new Date(s.getFullYear(), s.getMonth() + i, 1);
    out += '<div class="mini-cal"><div class="mc-title">' + MONTH_NAMES[d.getMonth()] + ' ' + d.getFullYear() + '</div>' +
      monthHTML(d.getFullYear(), d.getMonth(), true) + '</div>';
  }
  return out + '</div>';
}

function renderCmp(s) {
  const stats = [];
  for (let i = 0; i < 3; i++) {
    const d = new Date(s.getFullYear(), s.getMonth() + i, 1);
    const from = d.getTime(), to = new Date(d.getFullYear(), d.getMonth() + 1, 1).getTime();
    const items = [];
    Object.keys(histByDay).forEach(k => histByDay[k].forEach(it => {
      const t = it.ts * 1000;
      if (t >= from && t < to) items.push(it);
    }));
    const st = histStats(items);
    st.name = MONTH_NAMES[d.getMonth()] + ' ' + d.getFullYear();
    stats.push(st);
  }
  const rows = [
    ['Videos watched', stats.map(x => x.watched)],
    ['Revisions done', stats.map(x => x.done)],
    ['Revisions missed', stats.map(x => x.missed)],
    ['Still scheduled', stats.map(x => x.upcoming + x.due)],
    ['Completion rate', stats.map(x => x.rate === null ? '–' : x.rate + '%')]
  ];
  let html = '<table class="rules"><thead><tr><th></th>' + stats.map(x => '<th>' + x.name + '</th>').join('') + '</tr></thead><tbody>';
  rows.forEach(r => {
    html += '<tr><td><b>' + r[0] + '</b></td>' + r[1].map((v, i) => {
      let dl = '';
      if (i > 0 && typeof v === 'number' && typeof r[1][i-1] === 'number' && v !== r[1][i-1]) {
        const dd = v - r[1][i-1];
        dl = ' <span class="hint">(' + (dd > 0 ? '+' : '') + dd + ')</span>';
      }
      return '<td>' + v + dl + '</td>';
    }).join('') + '</tr>';
  });
  html += '</tbody></table>' + cmpBars(stats);
  document.getElementById('hist-cmp').innerHTML = html;
}

function cmpBars(stats) {
  const W = 600, H = 190, pL = 30, pR = 10, pT = 14, pB = 26;
  const maxV = Math.max(1, ...stats.map(s => Math.max(s.watched, s.done, s.missed)));
  const series = [['watched', HIST_COLORS.watched, 'Watched'], ['done', HIST_COLORS.done, 'Revised'], ['missed', HIST_COLORS.missed, 'Missed']];
  const band = (W - pL - pR) / stats.length;
  const bw = Math.min(34, (band - 40) / 3);
  let out = '';
  for (let k = 0; k <= 4; k++) {
    const v = maxV * k / 4, y = pT + (H - pT - pB) * (1 - k / 4);
    out += '<line x1="' + pL + '" y1="' + y + '" x2="' + (W - pR) + '" y2="' + y + '" stroke="#262a36"/>' +
           '<text x="' + (pL - 6) + '" y="' + (y + 3) + '" fill="#8a90a3" font-size="9" text-anchor="end">' + Math.round(v) + '</text>';
  }
  stats.forEach((s, i) => {
    const cx = pL + band * i + band / 2;
    series.forEach((sr, j) => {
      const v = s[sr[0]], h = (H - pT - pB) * v / maxV;
      const x = cx + (j - 1) * (bw + 4) - bw / 2;
      out += '<rect x="' + x.toFixed(1) + '" y="' + (H - pB - h).toFixed(1) + '" width="' + bw.toFixed(1) + '" height="' + h.toFixed(1) + '" rx="2" fill="' + sr[1] + '"/>' +
        (v ? '<text x="' + (x + bw / 2).toFixed(1) + '" y="' + (H - pB - h - 4).toFixed(1) + '" fill="#8a90a3" font-size="9" text-anchor="middle">' + v + '</text>' : '');
    });
    out += '<text x="' + cx.toFixed(1) + '" y="' + (H - 8) + '" fill="#8a90a3" font-size="10" text-anchor="middle">' + s.name.split(' ')[0] + '</text>';
  });
  return '<div class="chartlegend" style="margin-top:16px">' +
    series.map(sr => '<span><i class="sw" style="background:' + sr[1] + '"></i>' + sr[2] + '</span>').join('') + '</div>' +
    '<div class="chartbox"><svg viewBox="0 0 ' + W + ' ' + H + '" width="100%">' + out + '</svg></div>';
}

function showDay(k) {
  histSelDay = k;
  const box = document.getElementById('hist-day-box');
  const items = (histByDay[k] || []).slice().sort((a, b) => a.ts - b.ts);
  const d = new Date(k + 'T00:00:00');
  document.getElementById('hist-day-title').textContent =
    d.toLocaleDateString(undefined, {weekday:'long', year:'numeric', month:'long', day:'numeric'});
  box.classList.remove('hidden');
  function rowHTML(it) {
    const revN = (it.type === 'revision' && it.interval_idx >= 0)
      ? ' <span class="hint">revision ' + (it.interval_idx + 1) + ' of 5</span>' : '';
    const wsecs = (it.type === 'watched' && it.watch_secs >= 30)
      ? ' <span class="hint">' + fmtDur(it.watch_secs) + '</span>' : '';
    let actions = '';
    if (it.type === 'revision' && (it.status === 'due' || it.status === 'missed' || it.status === 'upcoming'))
      actions += '<button class="btn small" onclick="markRevDone(' + it.reminder_id + ')">did it ✓</button>';
    if (it.status === 'upcoming' || it.status === 'due')
      actions += '<a class="btn small ghost" style="text-decoration:none" target="_blank" href="' + gcalUrl(it) + '">+ GCal</a>';
    // Your note from Brain rides along, so the calendar says which lecture
    // an entry actually was.
    const sub = it.note ? '<span class="sub"><span class="note">' + esc(it.note) + '</span></span>' : '';
    return '<div class="fact"><span class="pill" style="color:' + histColor(it) + '">' + histStatusLabel(it) + '</span>' +
      '<span class="hint" style="min-width:70px">' + fmtTime(it.ts) + '</span>' +
      '<span class="title">' + histIcon(it) + ' ' + linkTitle(it.title, it.url) + revN + wsecs + sub + '</span>' + actions + '</div>';
  }
  const live = items.filter(it => it.status !== 'closed');
  const closed = items.filter(it => it.status === 'closed');
  let html = live.length ? live.map(rowHTML).join('') : '<div class="empty">nothing on this day</div>';
  if (closed.length) {
    html += '<details class="drop" style="margin-top:12px"><summary>' + closed.length + ' closed early' +
      ' — scheduled for this day, then dropped when you finished or dismissed the item</summary>' +
      '<div class="dropbody">' + closed.map(rowHTML).join('') + '</div></details>';
  }
  html += mitthuStepsHTML(k);
  document.getElementById('hist-day-items').innerHTML = html;
  if (histMode !== '3mo') redrawCal(); // refresh the selection highlight
}

async function markRevDone(id) {
  await api('/api/fact', {method:'POST', body: JSON.stringify({action:'reminder_done', id:id})});
  loadHistory();
}

function gcalUrl(it) {
  const p = d => d.toISOString().replace(/[-:]/g, '').split('.')[0] + 'Z';
  const st = new Date(it.ts * 1000), en = new Date(it.ts * 1000 + 1800000);
  const text = it.type === 'revision' ? 'Revise: ' + it.title : it.title;
  const details = 'Scheduled by MitthuAI' + (it.url ? '\n' + it.url : '');
  return 'https://calendar.google.com/calendar/render?action=TEMPLATE&text=' + encodeURIComponent(text) +
    '&dates=' + p(st) + '/' + p(en) + '&details=' + encodeURIComponent(details);
}

function exportICS() { location.href = '/api/calendar.ics?token=' + encodeURIComponent(TOKEN); }

async function loadSettings() {
  loadStorage();
  const s = await api('/api/status');
  document.getElementById('set-paused').checked = s.paused;
  document.getElementById('set-text').checked = s.capture_text;
  document.getElementById('set-urls').checked = s.capture_urls;
  document.getElementById('set-revise').checked = s.auto_revise;
  document.getElementById('set-login').checked = s.launch_at_login;
  document.getElementById('set-turbo').checked = s.turbo_embeddings;
  document.getElementById('emb-model').textContent = s.embeddings_model || '–';
  document.getElementById('openai-status').textContent = s.openai_key_set ? 'A key is saved in Keychain.' : 'No key saved.';
  document.getElementById('set-excluded').value = s.excluded_apps.join('\n');
  document.getElementById('set-video').value = (s.video_sources || []).join('\n');
  document.getElementById('set-dateorder').value = s.date_order || 'auto';
  const R = (id, v) => { const el = document.getElementById(id); if (el.type === 'checkbox') el.checked = !!v; else el.value = v; };
  R('rm-on', s.dl_enabled); R('rm-mail', s.dl_mail); R('rm-web', s.dl_web); R('rm-chat', s.dl_chats);
  R('rm-other', s.dl_other); R('rm-spoken', s.dl_spoken); R('rm-cap', String(s.dl_hourly_cap));
  R('rm-ignore', (s.dl_ignore || []).join('\n')); R('rm-daybefore', s.remind_day_before); R('rm-onday', s.remind_on_day);
  R('rm-lead', String(Math.round(s.min_lead_hours))); R('rm-quiet', s.quiet_hours);
  R('rm-qs', String(s.quiet_start)); R('rm-qe', String(s.quiet_end)); R('rm-rev', s.revision_enabled); R('rm-revdays', s.revision_days);
  document.querySelectorAll('#sec-reminders .rm-grid input, #rm-spoken, #rm-cap, #rm-ignore').forEach(el => el.disabled = !s.dl_enabled);
  document.getElementById('set-ai').checked = !!s.ai_enabled;
  document.getElementById('set-ai-url').value = s.ai_base_url || '';
  document.getElementById('set-ai-model').value = s.ai_model || '';
  document.getElementById('set-ai-provider').value = s.ai_provider || 'api';
  document.getElementById('set-ai-claude').value = s.ai_claude_model || 'haiku';
  document.getElementById('set-ai-gemini').dataset.want = s.ai_gemini_model || '';
  document.getElementById('set-ai-gemini').value = s.ai_gemini_model || '';
  aiShowProvider(s.ai_provider || 'api');
  document.getElementById('ai-status').textContent = (s.ai_key_set ? 'A key is saved in Keychain.' : 'No key saved.') +
    (s.ai_enabled && !s.ai_model ? ' Pick a model to finish.' : '');
  document.getElementById('set-model').checked = !!s.model_assist;
  document.getElementById('model-status').textContent = s.model_status || '–';
  MODEL_READY = !!s.model_assist && s.model_status === 'ready';
  document.getElementById('detection-log').textContent =
    (s.detection_log && s.detection_log.length) ? s.detection_log.slice().reverse().join('\n')
                                                : 'nothing decided yet — play something for a minute';
  document.getElementById('q-mode').textContent = s.embeddings ? 'semantic + keyword search' : 'keyword search only';
  const mcp = 'claude mcp add --transport http mitthuai http://localhost:' + s.port + '/mcp --header "Authorization: Bearer ' + s.token + '"';
  document.getElementById('mcp-code').textContent = mcp;
  document.getElementById('mcp-desktop').textContent = JSON.stringify({mcpServers:{mitthuai:{command:'npx',args:['mcp-remote','http://localhost:' + s.port + '/mcp','--header','Authorization: Bearer ' + s.token]}}});
  const paired = s.account_paired;
  document.getElementById('acct-status').textContent = paired ? 'connected — Claude.ai web can reach this Mac' : 'not connected';
  document.getElementById('acct-btn').textContent = paired ? 'Disconnect account' : 'Connect account';
  const c = s.counts;
  document.getElementById('data-counts').textContent =
    c.events + ' events · ' + c.chunks + ' text chunks (' + c.embedded + ' embedded) · ' +
    c.facts + ' facts · ' + (c.db_bytes/1048576).toFixed(1) + ' MB on disk';
  updateDot(s.paused);
}

async function saveSettings() {
  const body = {
    paused: document.getElementById('set-paused').checked,
    capture_text: document.getElementById('set-text').checked,
    capture_urls: document.getElementById('set-urls').checked,
    auto_revise: document.getElementById('set-revise').checked,
    launch_at_login: document.getElementById('set-login').checked,
    turbo_embeddings: document.getElementById('set-turbo').checked,
    excluded_apps: document.getElementById('set-excluded').value.split('\n').map(x => x.trim()).filter(Boolean),
    video_sources: document.getElementById('set-video').value.split('\n').map(x => x.trim()).filter(Boolean),
    date_order: document.getElementById('set-dateorder').value,
    model_assist: document.getElementById('set-model').checked
  };
  // Only send the key when the user typed one (never auto-clear on toggles).
  const key = document.getElementById('set-openai').value.trim();
  if (key) body.openai_api_key = key;
  await api('/api/settings', {method:'POST', body: JSON.stringify(body)});
  document.getElementById('set-openai').value = '';
  updateDot(body.paused);
  loadSettings();
}

async function saveReminders() {
  const v = id => document.getElementById(id);
  const body = {
    dl_enabled: v('rm-on').checked, dl_mail: v('rm-mail').checked, dl_web: v('rm-web').checked,
    dl_chats: v('rm-chat').checked, dl_other: v('rm-other').checked, dl_spoken: v('rm-spoken').checked,
    dl_hourly_cap: parseInt(v('rm-cap').value, 10),
    dl_ignore: v('rm-ignore').value.split('\n').map(x => x.trim()).filter(Boolean),
    remind_day_before: v('rm-daybefore').checked, remind_on_day: v('rm-onday').value,
    min_lead_hours: parseFloat(v('rm-lead').value), quiet_hours: v('rm-quiet').checked,
    quiet_start: parseInt(v('rm-qs').value, 10), quiet_end: parseInt(v('rm-qe').value, 10),
    revision_enabled: v('rm-rev').checked, revision_days: v('rm-revdays').value
  };
  await api('/api/settings', {method:'POST', body: JSON.stringify(body)});
  await loadSettings();
  v('rm-status').textContent = 'Saved. Timing changes apply to open items’ upcoming reminders too.';
}
async function loadStorage() {
  const box = document.getElementById('storage-box'); if (!box) return;
  let r; try { r = await api('/api/storage'); } catch (e) { box.innerHTML = '<p class="hint">Could not load.</p>'; return; }
  const mb = b => (b / 1048576).toFixed(0) + ' MB';
  const since = t => t ? new Date(t * 1000).toLocaleDateString(undefined, {day:'numeric', month:'short', year:'numeric'}) : '—';
  box.innerHTML = '<div class="pt-head"><span class="pt-pill">💾 ' + mb(r.bytes) + '</span><span class="pt-pill">📝 ' + r.chunks.toLocaleString() + ' text captures since ' + since(r.chunksSince) + '</span><span class="pt-pill">🦜 ' + r.log.toLocaleString() + ' log rows</span></div>' +
    '<div class="toggle-row"><div><b>🧹 Captured text</b><div class="hint">Most of the space. Activity, Brain and Story stay.</div></div>' +
      '<div class="row" style="gap:6px"><select id="st-days">' + [[15,'Older than 15 days'],[30,'Older than 30 days'],[60,'Older than 60 days'],[90,'Older than 90 days']].map(([v,t]) =>
        '<option value="' + v + '"' + (v === 30 ? ' selected' : '') + '>' + t + ' (' + (r.older[v] || 0).toLocaleString() + ')</option>').join('') + '</select>' +
      '<button class="btn small" onclick="cleanStorage(\'text\', +document.getElementById(\'st-days\').value)">Clean</button></div></div>' +
    '<div class="toggle-row"><div><b>🦜 Mitthu log</b><div class="hint">Reminders and AI checks. Your questions stay.</div></div>' +
      '<div class="row" style="gap:6px"><select id="st-log-days">' + [[15,'Older than 15 days'],[30,'Older than 30 days'],[60,'Older than 60 days'],[90,'Older than 90 days']].map(([v,t]) =>
        '<option value="' + v + '"' + (v === 15 ? ' selected' : '') + '>' + t + '</option>').join('') + '</select>' +
      '<button class="btn small" onclick="cleanStorage(\'log\', +document.getElementById(\'st-log-days\').value)">Clean</button></div></div>' +
    '<p class="hint" id="st-out">&nbsp;</p>';
}
async function cleanStorage(what, days) {
  const msg = what === 'text' ? 'Delete captured screen text older than ' + days + ' days? Search won’t find it any more. This can’t be undone.' : 'Clean Mitthu’s log older than ' + days + ' days?';
  if (!confirm(msg)) return;
  const out = document.getElementById('st-out');
  out.textContent = '🧹 Cleaning… on a big database this can take a minute or two. Keep this page open.';
  document.querySelectorAll('#storage-box button').forEach(b => b.disabled = true);
  try {
    const r = await api('/api/storage', {method:'POST', body: JSON.stringify({what, days})});
    await loadStorage();
    document.getElementById('st-out').textContent = '✓ Removed ' + r.removed.toLocaleString() + ' · ' + (r.before / 1048576).toFixed(0) + ' MB → ' + (r.after / 1048576).toFixed(0) + ' MB';
  } catch (e) { out.textContent = 'Cleaning failed — try again.'; document.querySelectorAll('#storage-box button').forEach(b => b.disabled = false); }
}
function aiShowProvider(p) {
  const cli = p === 'claude' || p === 'gemini';
  document.querySelectorAll('.ai-api, .ai-api-btns').forEach(el => el.style.display = cli ? 'none' : '');
  document.querySelectorAll('.ai-claude').forEach(el => el.style.display = p === 'claude' ? '' : 'none');
  document.querySelectorAll('.ai-gemini').forEach(el => el.style.display = p === 'gemini' ? '' : 'none');
  if (cli) api('/api/mitthu/' + p).then(c => {
    if (p === 'gemini' && c.models && c.models.length) {
      const sel = document.getElementById('set-ai-gemini'), want = sel.dataset.want || sel.value;
      sel.innerHTML = '<option value="">Default</option>' + c.models.map(m => '<option value="' + mtEsc(m.id) + '">' + mtEsc(m.name) + '</option>').join('');
      sel.value = want;
    }
    document.getElementById('ai-status').innerHTML = (c.loggedIn ? '✓ ' : '✗ ') + mtEsc(c.hint) +
      (p === 'claude' && !c.loggedIn && c.found ? ' In Terminal: <code>claude</code> → <code>/login</code>.' : '');
  }).catch(() => {});
}
function aiBody() {
  const b = {
    ai_enabled: document.getElementById('set-ai').checked,
    ai_base_url: document.getElementById('set-ai-url').value.trim(),
    ai_model: document.getElementById('set-ai-model').value.trim(),
    ai_provider: document.getElementById('set-ai-provider').value,
    ai_claude_model: document.getElementById('set-ai-claude').value,
    ai_gemini_model: document.getElementById('set-ai-gemini').value
  };
  const k = document.getElementById('set-ai-key').value.trim();
  if (k) b.ai_api_key = k;
  return b;
}
async function saveAI() {
  await api('/api/settings', {method:'POST', body: JSON.stringify(aiBody())});
  document.getElementById('set-ai-key').value = '';
  await loadSettings();
  document.getElementById('ai-status').textContent = 'Saved. ' + document.getElementById('ai-status').textContent;
}
function aiPreset(url, model) {
  document.getElementById('set-ai-url').value = url;
  if (model) document.getElementById('set-ai-model').value = model;
  document.getElementById('set-ai-model').focus();
}
async function clearAIKey() {
  await api('/api/settings', {method:'POST', body: JSON.stringify({ai_api_key: ''})});
  loadSettings();
}
async function testAI() {
  const st = document.getElementById('ai-status');
  st.textContent = 'Testing…';
  await api('/api/settings', {method:'POST', body: JSON.stringify(aiBody())});
  document.getElementById('set-ai-key').value = '';
  const r = await api('/api/ai/test', {method:'POST', body: '{}'});
  st.textContent = r.ok ? '✓ Works' + (r.tokens ? ' — that test used ' + r.tokens + ' tokens.' : '.') : '✗ ' + r.error;
}

async function toggleAccount() {
  const s = await api('/api/status');
  if (s.account_paired) {
    if (!confirm('Disconnect this Mac from your mitthuai account? Claude.ai web will no longer reach it.')) return;
    await api('/api/account/disconnect', {method:'POST'});
  } else {
    await api('/api/account/connect', {method:'POST'});
    alert('Opening mitthuai.com to sign in. After you finish, this Mac connects automatically within a minute.');
  }
  setTimeout(loadSettings, 1500);
}

async function purge() {
  const f = document.getElementById('purge-from').value, t = document.getElementById('purge-to').value;
  if (!f || !t) { alert('Pick both dates.'); return; }
  if (!confirm('Permanently delete all captured data from ' + f + ' to ' + t + '?')) return;
  await api('/api/purge', {method:'POST', body: JSON.stringify({from: new Date(f).getTime()/1000, to: new Date(t).getTime()/1000 + 86400})});
  loadSettings();
}

// ===== Testing: what the pet said, 👍/👎, why, and the report =====
let tsDays = 1, tsFilter = 'all', tsData = null;
const TS_KIND = {pulse:'⏱ Update', reminder:'⏰ Reminder', review:'⏰ Reminder', held:'🤫 Held back', nag:'🔥 Keep reminding', smart:'🧠 Tip', said:'💬 Message',
  insight:'💡 Noticed', notes:'📝 Screen read', question:'❓ Question', round:'🌙 Evening round', recap:'🏆 Recap', new:'🆕 New in Brain', ask:'🔍 Ask',
  chat:'💬 Casual question', choice:'👆 Choice', answer:'💬 Reply', meeting:'📅 Meeting', follow:'✅ Follow-up', video:'🎬 Video question'};
async function testingNav() {
  try { const d = await api('/api/mitthu/testing?days=1'); document.getElementById('tab-testing').classList.toggle('hidden', !d.stats.testing); return d; }
  catch (e) { return null; }
}
async function loadTesting() {
  const root = document.getElementById('ts-root');
  try { tsData = await api('/api/mitthu/testing?days=' + tsDays); } catch (e) { root.innerHTML = '<p class="hint">Could not load.</p>'; return; }
  tsRender();
}
function tsRow(r, s) {
  const f = r.fb, v = f ? f.vote : 0;
  const reasons = v > 0 ? s.likeReasons : v < 0 ? s.dislikeReasons : [];
  const day = tsDays > 1 ? new Date(r.ts * 1000).toLocaleDateString([], {weekday:'short', day:'numeric', month:'short'}) + ' · ' : '';
  return '<div class="ts-row' + (v < 0 ? ' down' : v > 0 ? ' up' : '') + '" data-log="' + (r.id || 0) + '" data-fb="' + (f ? f.id : 0) + '" data-vote="' + v + '">' +
    '<div class="ts-top"><span class="hint">' + day + fmtTime(r.ts) + '</span><span class="ts-kind">' + mtEsc(TS_KIND[r.kind] || r.kind) + '</span>' +
      '<span style="flex:1"></span><button class="ts-th' + (v > 0 ? ' on' : '') + '" data-ts="vote" data-v="1" title="Like">👍</button>' +
      '<button class="ts-th' + (v < 0 ? ' on' : '') + '" data-ts="vote" data-v="-1" title="Dislike">👎</button></div>' +
    '<div class="ts-said">' + mtEsc(r.said) + '</div>' +
    (r.title ? '<div class="hint">How: ' + mtEsc(r.title) + (r.provider ? ' · ' + mtEsc(r.provider) : '') + (r.ms ? ' · ' + (r.ms / 1000).toFixed(1) + ' s' : '') + '</div>' : '') +
    (v ? '<div class="ts-why">' + reasons.map(x => '<button class="ts-chip' + (f.reason === x ? ' on' : '') + '" data-ts="why" data-r="' + mtEsc(x) + '">' + mtEsc(x) + '</button>').join('') +
      '<input type="text" class="ts-note" data-ts="note" maxlength="1000" placeholder="Or write what to change, then Enter" value="' + mtEsc(f.comment) + '">' +
      (f.status === 'sent' ? '<span class="hint">sent ✓</span>' : '') + '<button class="ts-x" data-ts="del" title="Remove this feedback">✕</button></div>' : '') +
    ((r.input || r.output || r.error) ? '<details class="ts-det"><summary>Why it said this</summary>' +
      (r.error ? '<p class="hint">Error: ' + mtEsc(r.error) + '</p>' : '') +
      (r.input ? '<div class="k" style="margin-top:6px">What it was given</div><pre class="pt-pre">' + mtEsc(r.input) + '</pre>' : '') +
      (r.output ? '<div class="k" style="margin-top:6px">What the AI replied</div><pre class="pt-pre">' + mtEsc(r.output) + '</pre>' : '') + '</details>' : '') +
    '</div>';
}
const TS_FLOW =
  '<div class="fl-legend"><span><i style="border-color:rgba(124,108,255,.8)"></i>uses the AI</span><span><i style="border-color:rgba(255,180,84,.85)"></i>checked on this Mac (free)</span><span><i style="border-color:rgba(79,209,165,.85)"></i>goes out as it is</span></div>' +
  '<div class="fl-lane"><div class="fl-title">1 · What it learns from your screen</div><div class="fl-row">' +
    '<div class="fl-box"><b>🖥 Your screen</b><span>app, window title, the open window, text you read</span></div><i>→</i>' +
    '<div class="fl-box"><b>🗄 Saved on this Mac</b><span>activity and captured text, nothing uploaded</span></div><i>→</i>' +
    '<div class="fl-box ai"><b>📝 Screen reads</b><span>the AI reads 1–12× an hour, one thread a day</span></div><i>→</i>' +
    '<div class="fl-box"><b>🧠 Brain + notes</b><span>deadlines, bills, notes; context, week and month files</span></div></div></div>' +
  '<div class="fl-lane"><div class="fl-title">2 · How a regular update reaches you</div><div class="fl-row">' +
    '<div class="fl-box"><b>📊 Facts</b><span>today so far, usual at this hour, this week vs last, what’s coming</span></div><i>→</i>' +
    '<div class="fl-box ai"><b>✍️ Written ahead</b><span>the AI writes the next few, each with a show time</span></div><i>→</i>' +
    '<div class="fl-box check"><b>🔍 Fit check</b><span>your last 15 min, open window too: is it still right?</span></div><i>→</i>' +
    '<div class="fl-split"><div class="fl-box ok"><b>✓ Still fits</b><span>shown as written</span></div>' +
      '<div class="fl-box ai"><b>✗ Out of date</b><span>the AI writes it fresh now, else built-in words</span></div></div><i>→</i>' +
    '<div class="fl-box"><b>🦜 Pet bubble</b><span>on your goal: cheers you on · away: a gentle nudge</span></div></div>' +
    '<p class="hint" style="margin-top:8px">Quiet outside active hours, while you’re away or it’s paused, and within 5 min of another message. AI use stays under the hourly cap.</p></div>' +
  '<div class="fl-lane"><div class="fl-title">3 · Other messages</div><div class="fl-row">' +
    '<div class="fl-box ai"><b>⏰ Reminders</b><span>the AI can reword them or hold back noise</span></div>' +
    '<div class="fl-box check"><b>🔥 Keep reminding</b><span>urgent items come back until you act</span></div>' +
    '<div class="fl-box ai"><b>❓ Questions</b><span>casual ones, follow-ups, videos</span></div>' +
    '<div class="fl-box ai"><b>💡 Noticed</b><span>from the screen reads</span></div><i>→</i>' +
    '<div class="fl-box"><b>🦜 Pet bubble</b><span>one at a time, the rest wait</span></div></div></div>' +
  '<div class="fl-lane"><div class="fl-title">4 · The testing loop</div><div class="fl-row">' +
    '<div class="fl-box"><b>👍 / 👎</b><span>on every bubble</span></div><i>→</i>' +
    '<div class="fl-box"><b>💬 Why</b><span>pick a reason or write your own</span></div><i>→</i>' +
    '<div class="fl-box"><b>🧪 This tab</b><span>each one with why it was said</span></div><i>→</i>' +
    '<div class="fl-box"><b>📤 Send to us</b><span>a report saved for the next build</span></div><i>→</i>' +
    '<div class="fl-box ok"><b>🛠 Next build</b><span>fixes from your feedback</span></div></div></div>';
function tsRender() {
  const d = tsData, s = d.stats, name = mtEsc(s.petName || 'Mitthu');
  let rows = d.rows;
  if (tsFilter === 'rated') rows = rows.filter(r => r.fb);
  if (tsFilter === 'down') rows = rows.filter(r => r.fb && r.fb.vote < 0);
  if (tsFilter === 'none') rows = rows.filter(r => !r.fb);
  const every = (s.testing ? [5] : []).concat([10, 15, 20, 30, 60]);
  const chip = (k, t) => '<button class="ts-chip' + (tsFilter === k ? ' on' : '') + '" data-ts="filter" data-f="' + k + '">' + t + '</button>';
  const dayChip = (n, t) => '<button class="ts-chip' + (tsDays === n ? ' on' : '') + '" data-ts="days" data-d="' + n + '">' + t + '</button>';
  document.getElementById('ts-root').innerHTML =
    '<div class="section"><div class="sechead"><h2>🧪 Testing</h2><label class="ts-on"><input type="checkbox" data-ts="enable"' + (s.testing ? ' checked' : '') + '> Testing on</label></div>' +
      '<p class="hint">While Testing is on, every message from ' + name + ' has 👍 and 👎. Pick a reason or write your own, here or in the bubble. Updates can come every 5 min, and the hourly AI cap goes up to ' + s.budget + ' (' + s.aiCallsHour + ' used this hour).</p>' +
      '<div class="ts-cards"><div class="card"><div class="k">👍 Liked</div><div class="v">' + s.up + '</div></div>' +
        '<div class="card"><div class="k">👎 Disliked</div><div class="v">' + s.down + '</div></div>' +
        '<div class="card"><div class="k">📤 Not sent yet</div><div class="v">' + s.fresh + '</div></div></div>' +
      '<div class="row ts-actions"><label>Updates every <select data-ts="every">' + every.map(m => '<option value="' + m + '"' + (s.pulseEvery === m ? ' selected' : '') + '>' + (m === 60 ? '1 h' : m + ' min') + (m === 5 ? ' 🧪' : '') + '</option>').join('') + '</select></label>' +
        '<button class="btn" data-ts="send">📤 Send to us</button><button class="btn ghost" data-ts="copy">📋 Copy report</button>' +
        '<button class="btn ghost" data-ts="download">⬇️ Download .md</button><button class="btn ghost" data-ts="folder">📂 Folder</button></div>' +
      '<p class="hint" id="ts-msg">“Send to us” saves a report of the new feedback on this Mac, for the next build. Nothing is uploaded.</p>' +
      (s.sent && s.sent.length ? '<details class="rm-how"><summary>Sent reports (' + s.sent.length + ')</summary><p class="hint">' + s.sent.map(mtEsc).join('<br>') + '</p></details>' : '') +
    '</div>' +
    '<div class="section"><div class="sechead"><h2>What ' + name + ' said</h2><div class="ts-filters">' +
      chip('all', 'All') + chip('none', 'Not rated') + chip('rated', 'Rated') + chip('down', '👎 only') + '<span class="hint">·</span>' +
      dayChip(1, 'Today') + dayChip(3, '3 days') + dayChip(7, '7 days') + '</div></div>' +
      (rows.map(r => tsRow(r, s)).join('') || '<p class="hint">' + (d.rows.length ? 'Nothing matches this filter.' : 'Nothing said yet in this time.') + '</p>') +
    '</div>' +
    '<div class="section"><h2>How it works now</h2>' + TS_FLOW + '</div>';
}
async function tsPost(body) { return api('/api/mitthu/testing', {method:'POST', body: JSON.stringify(body)}); }
document.addEventListener('click', async e => {
  const b = e.target.closest && e.target.closest('#ts-root [data-ts]'); if (!b || b.tagName === 'INPUT' || b.tagName === 'SELECT') return;
  const row = b.closest('.ts-row'), fid = row ? +row.dataset.fb : 0, msg = document.getElementById('ts-msg');
  const act = b.dataset.ts;
  try {
    if (act === 'filter') { tsFilter = b.dataset.f; tsRender(); return; }
    if (act === 'days') { tsDays = +b.dataset.d; loadTesting(); return; }
    if (act === 'vote') {
      const v = +b.dataset.v;
      if (fid && +row.dataset.vote === v) await tsPost({action:'delete', id: fid});          // tap again: take it back
      else if (fid) await tsPost({action:'edit', id: fid, vote: v, reason: ''});
      else await tsPost({action:'vote', logId: +row.dataset.log, vote: v});
      return loadTesting();
    }
    if (act === 'why') { const on = b.classList.contains('on'); await tsPost({action:'edit', id: fid, reason: on ? '' : b.dataset.r}); return loadTesting(); }
    if (act === 'del') { await tsPost({action:'delete', id: fid}); return loadTesting(); }
    if (act === 'send') {
      const r = await tsPost({action:'send'});
      msg.textContent = r.ok ? '✓ Sent ' + r.count + ' item' + (r.count === 1 ? '' : 's') + ' — saved as ' + r.path : (r.error || 'Nothing to send.');
      const keep = msg.textContent; await loadTesting(); document.getElementById('ts-msg').textContent = keep; return;
    }
    if (act === 'copy' || act === 'download') {
      const r = await tsPost({action:'report', onlyNew: false});
      if (!r.count) { msg.textContent = 'No feedback yet — rate a message first.'; return; }
      if (act === 'copy') { await navigator.clipboard.writeText(r.text); msg.textContent = '✓ Copied the report (' + r.count + ' items).'; }
      else {
        const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob([r.text], {type: 'text/markdown'}));
        a.download = 'mitthu-testing-' + todayStr() + '.md'; a.click(); URL.revokeObjectURL(a.href);
        msg.textContent = '✓ Downloaded (' + r.count + ' items).';
      }
      return;
    }
    if (act === 'folder') { await tsPost({action:'reveal'}); return; }
  } catch (err) { if (msg) msg.textContent = 'Error: ' + err.message; }
});
document.addEventListener('change', async e => {
  const t = e.target; if (!t.closest || !t.closest('#ts-root') || !t.dataset.ts) return;
  if (t.dataset.ts === 'enable' || t.dataset.ts === 'every') {
    const body = {action:'enable'};
    if (t.dataset.ts === 'enable') { body.on = t.checked; if (!t.checked && tsData.stats.pulseEvery === 5) body.pulseEvery = 15; }
    else body.pulseEvery = parseInt(t.value, 10);
    await tsPost(body); if (ptDraft) loadPet(); await testingNav(); return loadTesting();
  }
  if (t.dataset.ts === 'note') {
    const row = t.closest('.ts-row'); await tsPost({action:'edit', id: +row.dataset.fb, comment: t.value});
    document.getElementById('ts-msg').textContent = '✓ Saved your words.';
  }
});
document.addEventListener('keydown', e => { if (e.key === 'Enter' && e.target.classList && e.target.classList.contains('ts-note')) e.target.blur(); });
function updateDot(paused) {
  document.getElementById('dot').className = 'dot' + (paused ? ' paused' : '');
  document.getElementById('statustext').textContent = paused ? 'paused' : 'tracking';
}

// A reminder click opens "/#brain" — land on that tab.
if (['story','brain','history','search','trends','rules','mitthu','pet','settings','testing'].includes(location.hash.slice(1))) show(location.hash.slice(1));
else loadToday();
testingNav();
api('/api/rules').then(r => { if (r.categories && r.categories.length) CATEGORIES = r.categories; }).catch(()=>{});
api('/api/status').then(s => {
  updateDot(s.paused);
  MODEL_READY = !!s.model_assist && s.model_status === 'ready';
}).catch(()=>{});
setInterval(() => { if (!document.getElementById('view-today').classList.contains('hidden')) loadToday(); }, 60000);
</script>
</body>
</html>
"""#
}
