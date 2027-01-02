// Made by Blood3. The page itself is page.wasm, written in Blood.
const root = document.querySelector("#page"), wallets = new Map(), uuids = new Set();
const store = { get: () => { try { return localStorage.getItem("wallet") } catch { return null } },
  set: (id) => { try { id ? localStorage.setItem("wallet", id) : localStorage.removeItem("wallet") } catch {} } };
const keep = { get: () => { try { return localStorage.getItem("blood3") ?? "" } catch { return "" } },
  set: (text) => { try { text ? localStorage.setItem("blood3", text) : localStorage.removeItem("blood3") } catch {} } };
let socket = null, kept = "", step, watching = false, beat = false, wallet = "";

// Make `old` match `now`, touching only what differs, so focus and typing survive.
function patch(old, now) {
  if (old.nodeName !== now.nodeName || old.id !== now.id) return old.replaceWith(now);
  if (old.nodeType !== 1) { if (old.data !== now.data) old.data = now.data; return }
  for (const { name } of [...old.attributes]) if (!now.hasAttribute(name)) old.removeAttribute(name);
  for (const { name, value } of now.attributes) if (old.getAttribute(name) !== value) old.setAttribute(name, value);
  if ("value" in old && old.nodeName !== "BUTTON" && now.hasAttribute("value") && old !== document.activeElement) old.value = now.getAttribute("value");
  children(old, now);
}
function children(old, now) {
  const was = [...old.childNodes], next = [...now.childNodes];
  next.forEach((n, i) => was[i] ? patch(was[i], n) : old.append(n));
  was.slice(next.length).forEach((n) => n.remove());
}

// Messages to and from Blood.
async function load() {
  const file = await fetch("page.wasm");
  if (!file.ok) throw new Error("page.wasm is missing");
  const { instance: { exports: x } } = await WebAssembly.instantiate(await file.arrayBuffer(), {});
  x.__wasm_call_ctors?.();
  const room = (bytes, use) => {
    const at = x.blood_alloc(bytes.length, 16) >>> 0;
    if (!at) throw new Error("out of memory");
    new Uint8Array(x.memory.buffer, at, bytes.length).set(bytes);
    try { return use(at, bytes.length) } finally { x.blood_free(at, bytes.length) }
  };
  const session = x.blood3_open();
  return (message) => {
    const size = room(new TextEncoder().encode(JSON.stringify({ ...message, now: Math.floor(Date.now() / 1000) })), (at, n) => x.blood3_step(session, at, n)) >>> 0;
    if (!size) throw new Error("the page refused a message");
    return room(new Uint8Array(size), (at, n) => {
      x.blood3_read(session, at, n);
      return JSON.parse(new TextDecoder().decode(new Uint8Array(x.memory.buffer, at, n)));
    });
  };
}
function tell(message) {
  const out = step(message);
  children(root, new DOMParser().parseFromString(out.html, "text/html").body);
  watching = out.watch;
  if (out.wallet !== wallet) { wallet = out.wallet; if (wallet) store.set(wallet) }
  if (out.keep !== kept) { kept = out.keep; keep.set(kept) }
  if (out.socket && !socket) dial(out.socket);
  for (const text of out.send) if (socket?.readyState === 1) socket.send(text);
  if (out.hang && socket) hangUp();
  const back = (replies) => tell({ kind: "replies", replies });
  const chains = {};
  for (const c of out.calls) if (c.via === "rpc") (chains[c.rpc] ??= []).push(c);
  for (const rpc in chains) askChain(rpc, chains[rpc]).then(back);
  for (const c of out.calls) if (c.via !== "rpc") askOne(c).then((r) => back([r]));
  if (out.beat && !beat) { beat = true; setTimeout(() => { beat = false; tell({ kind: "beat" }) }, 600) }
}

// The chain, wallets and files.
const failure = (e) => ({ code: Number.isSafeInteger(e?.code) ? e.code : 0, message: String(e?.message ?? e ?? ""),
  data: [e?.data, e?.data?.data, e?.data?.originalError?.data].find((d) => typeof d === "string") ?? "" });
const reply = (id, r) => r && "result" in r ? { id, result: r.result } : { id, error: failure(r?.error) };
const post = async (rpc, body) => (await fetch(rpc, { method: "POST", headers: { "content-type": "application/json" },
  body: JSON.stringify(body), signal: AbortSignal.timeout(15000) })).json();
async function askChain(rpc, calls) {
  const body = calls.map(({ id, method, params }) => ({ jsonrpc: "2.0", id, method, params }));
  try {
    const all = await post(rpc, body);
    if (Array.isArray(all)) return calls.map((c) => reply(c.id, all.find((r) => r.id === c.id)));
    return await Promise.all(body.map(async (one) => reply(one.id, await post(rpc, one)))); // no batches here
  } catch (e) { return calls.map((c) => ({ id: c.id, error: failure(e) })) }
}
async function askOne({ id, via, wallet, method, params }) {
  try {
    if (via === "wallet") return { id, result: (await wallets.get(wallet).request({ method, params })) ?? null };
    const file = await fetch(method, { signal: AbortSignal.timeout(20000) });
    if (!file.ok) throw new Error(`${method} is missing`);
    return { id, result: await file.text() };
  } catch (e) { return { id, error: failure(e) } }
}
function found(id, name, icon, provider, uuid) {
  if (!id || uuids.has(uuid)) return;
  // Two wallets can claim one name, and only one of them is honest. Show both.
  while (wallets.has(id)) id += "+";
  uuids.add(uuid);
  wallets.set(id, provider);
  provider.on?.("accountsChanged", (accounts) => tell({ kind: "accounts", id, accounts }));
  provider.on?.("chainChanged", (chain) => tell({ kind: "chain", id, chain: String(chain) }));
  tell({ kind: "wallet", id, name, icon });
  if (id === store.get()) tell({ kind: "resume", id });
}

// The line to a phone wallet. Everything on it is sealed and opened in Blood.
function hangUp() { const s = socket; socket = null; s.onopen = s.onmessage = s.onclose = null; s.close(); tell({ kind: "socket", state: "closed" }) }
function dial(address) {
  try { socket = new WebSocket(address) } catch { return setTimeout(() => tell({ kind: "socket", state: "closed" })) }
  const s = socket;
  s.onopen = () => tell({ kind: "socket", state: "open" });
  s.onmessage = ({ data }) => tell({ kind: "socket", state: "text", text: String(data) });
  // Redialled on the next tick, if it's still wanted.
  s.onclose = () => { if (socket === s) { socket = null; setTimeout(() => tell({ kind: "socket", state: "closed" }), 1500) } };
}
// Phones drop the line while you're in another app, often without saying so.
let left = 0;
document.addEventListener("visibilitychange", () => {
  if (document.hidden) left = Date.now(); else if (step) { if (socket && Date.now() - left > 2000) hangUp(); tell({ kind: "tick" }) }
});

// What visitors do.
const act = (e, what) => {
  const el = e.target.closest?.(`[data-${what}]`);
  if (el && !el.disabled) tell({ kind: "event", name: el.dataset[what], value: what === "on" ? el.dataset.value ?? "" : el.value });
};
addEventListener("click", (e) => { if (e.target.closest?.("[data-forget]")) store.set(""); act(e, "on") });
addEventListener("input", (e) => act(e, "input"));
addEventListener("keydown", (e) => {
  if (e.target.matches?.("input, textarea, select") || e.ctrlKey || e.metaKey || e.altKey) return;
  const el = document.querySelector(`[data-key="${CSS.escape(e.key)}"]`);
  if (el && !el.disabled) tell({ kind: "event", name: el.dataset.on ?? "", value: el.dataset.value ?? "" });
});

load().then((ready) => {
  step = ready;
  kept = keep.get();
  const luck = "0x" + [...crypto.getRandomValues(new Uint8Array(32))].map((b) => b.toString(16).padStart(2, "0")).join("");
  tell({ kind: "start", host: location.host, page: location.origin + location.pathname, luck, kept });
  addEventListener("eip6963:announceProvider", ({ detail }) => {
    const { rdns, name, icon, uuid } = detail?.info ?? {};
    if (detail?.provider) found(String(rdns ?? ""), String(name ?? "Wallet"), String(icon ?? ""), detail.provider, String(uuid || rdns));
  });
  dispatchEvent(new Event("eip6963:requestProvider"));
  // Older wallets only set window.ethereum.
  setTimeout(() => { if (!wallets.size && window.ethereum) found("browser", "Browser wallet", "", window.ethereum, "browser") }, 300);
  let odd = false;
  setInterval(() => { odd = !odd; if (watching || (odd && !document.hidden)) tell({ kind: "tick" }) }, 2000);
}).catch((e) => {
  console.error(e);
  root.prepend(Object.assign(document.createElement("p"), { role: "alert", textContent: "The page didn't load fully. Refresh to try again." }));
});
