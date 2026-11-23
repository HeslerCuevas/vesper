// Vesper mockups: shared sample vault and markup helpers.
// Every direction renders the SAME memories so only the design differs.

window.V = (() => {
  const now = Date.now();

  /** Sample Guest Vault excerpt (fictional people, no trademarks). */
  const cards = [
    {
      id: "wifi", kind: "expiring", badges: ["text"], headline: "Café wifi password",
      preview: "lantern42 — only need it for today", stamp: "Colonial Zone · 26°C · Clear · Mon 09:12",
      expiresAt: now + (47 * 60 + 12) * 1000, age: "2h ago",
    },
    {
      id: "apartments", kind: "voice", badges: ["voice", "table"], headline: "Comparing three apartments",
      preview: "The one on Duarte is cheapest, Piantini has the balcony but costs more…",
      stamp: "Piantini · 27°C · Rain · Tue 21:14", duration: "1:42", age: "Today",
      table: { headers: ["Place", "Rent", "Balcony"], rows: [["Duarte", "$600", "No"], ["Piantini", "$950", "Yes"], ["Naco", "—", "Yes"]] },
      fractures: [],
    },
    {
      id: "flutter", kind: "contradiction", badges: ["text"], headline: "Build the hackathon app in Flutter",
      preview: "Decided: one codebase for web and Android, ship the APK on Releases.",
      stamp: "Home · 24°C · Cloudy · Sun 22:40", age: "Today",
      ghost: { when: "3 months ago", quote: "I really don't like Flutter's tooling, never again." },
    },
    {
      id: "trial", kind: "task", badges: ["image", "text", "combo"], headline: "Cancel the design tool trial",
      preview: "Screenshot of the billing page — trial converts to paid on Friday.",
      stamp: "Office · 28°C · Clear · Mon 14:03", age: "3 days ago", due: "Fri Nov 27", ember: "amber",
    },
    {
      id: "pricing", kind: "link", badges: ["link", "image", "combo"], headline: "Dark pricing page layout",
      preview: "Three tiers, highlighted middle plan, green call to action. Use for the landing page.",
      stamp: "Café · 26°C · Clear · Sat 11:20", age: "5 days ago", domain: "example.com/pricing",
    },
    {
      id: "divining", kind: "divining", badges: ["image"], headline: "Screenshot of a concert flyer",
      preview: "Just captured", stamp: "Colonial Zone · 26°C · Clear · Mon 09:40", age: "Now",
    },
    {
      id: "braindump", kind: "braindump", badges: ["voice"], headline: "Walk home brain dump",
      preview: "4 topics: portfolio site, Carlos’ birthday, gym plan, the pricing idea",
      stamp: "Gazcue · 25°C · Drizzle · Thu 19:05", duration: "6:12", age: "1 week ago",
      fractures: [0.22, 0.48, 0.71], misted: "3w",
    },
    {
      id: "restaurant", kind: "text", badges: ["text"], headline: "Restaurant Carlos recommended",
      preview: "Small family place behind the cathedral, order the sancocho, closed Mondays.",
      stamp: "Zona Universitaria · 29°C · Clear · Fri 13:30", age: "3 weeks ago", misted: "3w",
    },
    {
      id: "ideas", kind: "text", badges: ["text"], headline: "Ideas about pricing models",
      preview: "Pay-what-you-want for students, a lifetime tier for early backers…",
      stamp: "Library · 22°C · Overcast · Wed 16:12", age: "6 months ago", misted: "6m",
    },
    {
      id: "locker", kind: "pinned", badges: ["text"], headline: "Locker code and gym rules",
      preview: "Locker 214, code 7731. Towels at the front desk, closes 22:00.",
      stamp: "Gym · 27°C · Rain · Tue 07:02", age: "4 months ago", pinned: true,
    },
  ];

  /** Deterministic oscilloscope path for the EVP waveform. */
  function evpPath(seed, width = 240, height = 36, points = 96) {
    let s = seed * 9301 + 49297;
    const rand = () => ((s = (s * 9301 + 49297) % 233280) / 233280);
    const mid = height / 2;
    let d = `M0 ${mid}`;
    for (let i = 1; i <= points; i++) {
      const x = (i / points) * width;
      const env = Math.sin((i / points) * Math.PI) * 0.75 + 0.25;
      const y = mid + (rand() - 0.5) * height * env * (i % 2 ? 1 : -1);
      d += ` L${x.toFixed(1)} ${y.toFixed(1)}`;
    }
    return d;
  }

  const esc = (t) => String(t).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);

  const h = {
    badges: (c) => `<div class="badges">${c.badges.map((b) => `<span class="badge ${b}">${b.toUpperCase()}</span>`).join("")}</div>`,
    stamp: (c) => `<div class="stamp t-stamp">${esc(c.age)} · ${esc(c.stamp)}</div>`,
    evp: (c, seed = 3) => {
      const fr = (c.fractures || []).map((f) => `<line class="fracture" x1="${f * 240}" y1="-4" x2="${f * 240}" y2="40"/>`).join("");
      return `<div class="evp"><span class="play" aria-label="Play">▶</span>
        <svg viewBox="0 0 240 36" preserveAspectRatio="none"><path d="${evpPath(seed)}"/>${fr}</svg>
        <span class="time">${c.duration}</span></div>`;
    },
    table: (c) => `<table class="mini-table"><thead><tr>${c.table.headers.map((x) => `<th>${x}</th>`).join("")}</tr></thead>
      <tbody>${c.table.rows.map((r) => `<tr>${r.map((x) => `<td>${x}</td>`).join("")}</tr>`).join("")}</tbody></table>`,
    thumb: () => `<div class="thumb"><div class="col" style="left:6%"></div><div class="col mid" style="left:38%"></div>
      <div class="col" style="left:70%"></div><div class="cta" style="left:42%"></div></div>`,
    taskChips: (c) => `<div class="chips"><span class="chip teal">✓ Mark done</span><span class="chip amber">📅 ${c.due}</span><span class="chip">Dismiss</span></div>`,
    expiryChips: () => `<div class="chips"><span class="chip crimson">⌛ <span class="countdown" data-countdown></span></span><span class="chip">+24h</span><span class="chip">Keep forever</span></div>`,
    phantom: (c) => `<span class="phantom" tabindex="0" aria-label="Contradicts an earlier note">◐</span>
      <div class="ghost"><div class="t-stamp">Earlier · ${c.ghost.when}</div><q>${esc(c.ghost.quote)}</q>
      <div class="chips"><span class="chip">Dismiss</span><span class="chip teal">I changed my mind</span></div></div>`,
    cardClass: (c) => [
      "card",
      c.misted === "3w" ? "misted-3w" : "",
      c.misted === "6m" ? "misted-6m" : "",
      c.kind === "expiring" ? "ember urgent" : "",
      c.ember === "amber" ? "ember" : "",
      c.kind === "contradiction" ? "has-phantom" : "",
    ].join(" "),
    pinMark: () => `<span class="t-stamp" style="color:var(--amber)">● PINNED</span>`,
  };

  /** Lantern glow that follows the pointer inside each frame. */
  function lanterns() {
    document.querySelectorAll(".frame").forEach((frame) => {
      const glow = document.createElement("div");
      glow.className = "lantern";
      frame.appendChild(glow);
      frame.addEventListener("pointermove", (e) => {
        const r = frame.getBoundingClientRect();
        glow.style.left = `${e.clientX - r.left}px`;
        glow.style.top = `${e.clientY - r.top}px`;
      });
    });
  }

  function countdowns() {
    const tick = () => {
      document.querySelectorAll("[data-countdown]").forEach((el) => {
        const left = Math.max(0, cards[0].expiresAt - Date.now());
        const m = Math.floor(left / 60000), s = Math.floor((left % 60000) / 1000);
        el.textContent = `${String(m).padStart(2, "0")}:${String(s).padStart(2, "0")}`;
      });
    };
    tick();
    setInterval(tick, 1000);
  }

  function reducedMotionToggle() {
    document.querySelectorAll("[data-toggle-motion]").forEach((b) =>
      b.addEventListener("click", () => document.body.classList.toggle("reduced")));
  }

  function boot(render) {
    render();
    lanterns();
    countdowns();
    reducedMotionToggle();
  }

  return { cards, h, esc, boot, evpPath };
})();
