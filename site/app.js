// Interactive terminal playground, shell tabs, copy buttons, and docs module explorer.

const SCENARIOS = {
  blood: {
    title: "freya@workstation — ~/Projects/rook (Blood 0.0.22)",
    html: `<div class="term-line"><span class="term-cyan">rook</span> on <span class="term-purple">⎇ main</span> <span class="term-blood">[!]</span> via <span class="term-blood">🩸 v0.0.22</span></div>
<div class="term-line"><span class="term-sage">❯</span> <span class="term-white">blood test src</span></div>
<div class="term-line term-dim">ok listed=0 picked=58 executed=58 passed=58 failed=0</div>
<div class="term-line">&nbsp;</div>
<div class="term-line"><span class="term-cyan">rook</span> on <span class="term-purple">⎇ main</span> <span class="term-blood">[!]</span> via <span class="term-blood">🩸 v0.0.22</span> took <span class="term-amber">2s</span></div>
<div class="term-line"><span class="term-sage">❯</span> <span class="cursor"></span></div>`
  },
  rust: {
    title: "freya@workstation — ~/Projects/dropet-rs (Rust + Git)",
    html: `<div class="term-line"><span class="term-cyan">dropet-rs</span> on <span class="term-purple">⎇ main</span> <span class="term-blood">[!?]</span> is <span class="term-amber">📦 v0.1.0</span> via <span class="term-blood">🦀 v1.100.1</span></div>
<div class="term-line"><span class="term-sage">❯</span> <span class="term-white">rook timings</span></div>
<div class="term-line term-dim"> directory  -  12us   -  "dropet-rs"</div>
<div class="term-line term-dim"> git_branch -  48us   -  "on ⎇ main"</div>
<div class="term-line term-dim"> rust       -  91us   -  "via 🦀 v1.100.1"</div>
<div class="term-line"><span class="term-sage">❯</span> <span class="cursor"></span></div>`
  },
  error: {
    title: "freya@workstation — nonzero exit + jobs + duration",
    html: `<div class="term-line"><span class="term-blood">✗ 1</span> <span class="term-cyan">dropet-rs</span> on <span class="term-purple">⎇ main</span> <span class="term-blood">[!?]</span> via <span class="term-blood">🦀 v1.100.1</span> took <span class="term-amber">6s</span></div>
<div class="term-line"><span class="term-blue">✦2</span> <span class="term-blood">❯</span> <span class="term-white">rook explain --status 1 --jobs 2 --cmd-duration 6000</span></div>
<div class="term-line term-dim"> status       -  The status of the last command</div>
<div class="term-line term-dim"> jobs         -  The number of currently running background jobs</div>
<div class="term-line term-dim"> cmd_duration -  How long the last command took to execute</div>
<div class="term-line"><span class="term-sage">❯</span> <span class="cursor"></span></div>`
  },
  cloud: {
    title: "freya@prod-bastion — Kubernetes + AWS + Terraform",
    html: `<div class="term-line"><span class="term-cyan">☸ prod-us-east (api)</span> in <span class="term-cyan">infra/cluster</span> on <span class="term-purple">⎇ release</span> via <span class="term-purple">💠 prod</span> on <span class="term-amber">☁️  ops (us-east-1)</span></div>
<div class="term-line"><span class="term-sage">❯</span> <span class="term-white">rook module kubernetes</span></div>
<div class="term-line"><span class="term-cyan">☸ prod-us-east (api)</span> in</div>
<div class="term-line">&nbsp;</div>
<div class="term-line"><span class="term-cyan">☸ prod-us-east (api)</span> in <span class="term-cyan">infra/cluster</span> on <span class="term-purple">⎇ release</span></div>
<div class="term-line"><span class="term-sage">❯</span> <span class="cursor"></span></div>`
  },
  claude: {
    title: "Claude Code Statusline — rook statusline claude-code",
    html: `<div class="term-line term-dim">$ echo '{"model":{"display_name":"Claude Opus"},"cost":{"total_cost_usd":1.42},"context_window":{"used_percentage":64}}' | rook statusline claude-code</div>
<div class="term-line">&nbsp;</div>
<div class="term-line"><span class="term-blue">🤖 Claude Opus</span> on <span class="term-purple">⎇ main</span> <span class="term-amber">███▒░ 64%</span> <span class="term-amber">💰 $1.42</span></div>
<div class="term-line">&nbsp;</div>
<div class="term-line"><span class="term-cyan">rook</span> on <span class="term-purple">⎇ main</span> via <span class="term-blood">🩸 v0.0.22</span></div>
<div class="term-line"><span class="term-sage">❯</span> <span class="cursor"></span></div>`
  }
};

const SHELL_SNIPPETS = {
  bash: {
    file: "~/.bashrc",
    code: 'eval "$(rook init bash)"'
  },
  zsh: {
    file: "~/.zshrc",
    code: 'eval "$(rook init zsh)"'
  },
  fish: {
    file: "~/.config/fish/config.fish",
    code: "rook init fish | source"
  },
  powershell: {
    file: "$PROFILE",
    code: "rook init powershell | Out-String | Invoke-Expression"
  },
  nushell: {
    file: "~/.config/nushell/config.nu",
    code: "rook init nushell | save -f ~/.cache/rook.nu\nsource ~/.cache/rook.nu"
  },
  elvish: {
    file: "~/.config/elvish/rc.elv",
    code: "eval (rook init elvish | slurp)"
  },
  tcsh: {
    file: "~/.tcshrc",
    code: "eval `rook init tcsh`"
  },
  xonsh: {
    file: "~/.xonshrc",
    code: "execx($(rook init xonsh))"
  },
  ion: {
    file: "~/.config/ion/initrc",
    code: "eval $(rook init ion)"
  },
  cmd: {
    file: "cmd.exe (batch)",
    code: "rook init cmd"
  }
};

// Wire terminal scenarios
document.querySelectorAll("[data-scenario]").forEach((btn) => {
  btn.addEventListener("click", () => {
    const key = btn.getAttribute("data-scenario");
    const sc = SCENARIOS[key];
    if (!sc) return;
    document.querySelectorAll("[data-scenario]").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    const body = document.getElementById("terminal-body");
    const title = document.getElementById("terminal-title");
    if (body) body.innerHTML = sc.html;
    if (title) title.textContent = sc.title;
  });
});

// Wire shell install tabs
document.querySelectorAll("[data-shell]").forEach((btn) => {
  btn.addEventListener("click", () => {
    const key = btn.getAttribute("data-shell");
    const sn = SHELL_SNIPPETS[key];
    if (!sn) return;
    document.querySelectorAll("[data-shell]").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    const fileEl = document.getElementById("shell-file");
    const codeEl = document.getElementById("shell-code");
    if (fileEl) fileEl.textContent = sn.file;
    if (codeEl) codeEl.textContent = sn.code;
  });
});

// Copy buttons
document.querySelectorAll("[data-copy]").forEach((btn) => {
  btn.addEventListener("click", async () => {
    const targetId = btn.getAttribute("data-copy");
    const el = targetId ? document.getElementById(targetId) : null;
    const text = el ? el.textContent.trim() : btn.getAttribute("data-copy-text") || "";
    if (!text) return;
    try {
      await navigator.clipboard.writeText(text);
      const prev = btn.textContent;
      btn.textContent = "Copied";
      btn.classList.add("copied");
      setTimeout(() => {
        btn.textContent = prev;
        btn.classList.remove("copied");
      }, 1400);
    } catch {
      btn.textContent = "Select to copy";
    }
  });
});

// Docs module explorer
const moduleGrid = document.getElementById("module-grid");
if (moduleGrid) {
  const MODULES = [
    // Blood + languages/tools (54)
    ["blood", "lang"], ["buf", "lang"], ["bun", "lang"], ["c", "lang"], ["cmake", "lang"],
    ["cobol", "lang"], ["cpp", "lang"], ["crystal", "lang"], ["daml", "lang"], ["dart", "lang"],
    ["deno", "lang"], ["dotnet", "lang"], ["elixir", "lang"], ["elm", "lang"], ["erlang", "lang"],
    ["fennel", "lang"], ["fortran", "lang"], ["gleam", "lang"], ["golang", "lang"], ["gradle", "lang"],
    ["haskell", "lang"], ["haxe", "lang"], ["helm", "lang"], ["java", "lang"], ["julia", "lang"],
    ["kotlin", "lang"], ["lua", "lang"], ["maven", "lang"], ["mojo", "lang"], ["nim", "lang"],
    ["nodejs", "lang"], ["ocaml", "lang"], ["odin", "lang"], ["opa", "lang"], ["perl", "lang"],
    ["php", "lang"], ["pixi", "lang"], ["purescript", "lang"], ["python", "lang"], ["quarto", "lang"],
    ["raku", "lang"], ["red", "lang"], ["rlang", "lang"], ["ruby", "lang"], ["rust", "lang"],
    ["scala", "lang"], ["solidity", "lang"], ["swift", "lang"], ["terraform", "lang"], ["typst", "lang"],
    ["vagrant", "lang"], ["vlang", "lang"], ["xmake", "lang"], ["zig", "lang"],
    // VCS (14)
    ["fossil_branch", "vcs"], ["fossil_metrics", "vcs"], ["git_branch", "vcs"], ["git_commit", "vcs"],
    ["git_metrics", "vcs"], ["git_state", "vcs"], ["git_status", "vcs"], ["hg_branch", "vcs"],
    ["hg_state", "vcs"], ["jj_bookmark", "vcs"], ["jj_change", "vcs"], ["jj_metrics", "vcs"],
    ["jj_status", "vcs"], ["pijul_channel", "vcs"], ["vcs", "vcs"], ["vcsh", "vcs"],
    // Cloud & Env (16)
    ["aws", "cloud"], ["azure", "cloud"], ["conda", "cloud"], ["direnv", "cloud"],
    ["docker_context", "cloud"], ["gcloud", "cloud"], ["guix_shell", "cloud"], ["kubernetes", "cloud"],
    ["meson", "cloud"], ["mise", "cloud"], ["nats", "cloud"], ["nix_shell", "cloud"],
    ["openstack", "cloud"], ["package", "cloud"], ["pulumi", "cloud"], ["scaleway", "cloud"],
    ["singularity", "cloud"], ["spack", "cloud"],
    // System & Shell (19)
    ["battery", "sys"], ["character", "sys"], ["cmd_duration", "sys"], ["container", "sys"],
    ["directory", "sys"], ["fill", "sys"], ["hostname", "sys"], ["jobs", "sys"],
    ["line_break", "sys"], ["localip", "sys"], ["memory_usage", "sys"], ["netns", "sys"],
    ["os", "sys"], ["shell", "sys"], ["shlvl", "sys"], ["status", "sys"],
    ["sudo", "sys"], ["time", "sys"], ["username", "sys"],
    // AI / Custom (5)
    ["claude_context", "ai"], ["claude_cost", "ai"], ["claude_model", "ai"],
    ["custom", "custom"], ["env_var", "custom"]
  ];

  let activeCat = "all";
  let query = "";

  const renderModules = () => {
    const filtered = MODULES.filter(([name, cat]) => {
      const catOk = activeCat === "all" || cat === activeCat;
      const qOk = !query || name.includes(query);
      return catOk && qOk;
    });
    const countEl = document.getElementById("module-count");
    if (countEl) countEl.textContent = `${filtered.length} / ${MODULES.length} modules`;
    moduleGrid.innerHTML = filtered
      .map(([name, cat]) => {
        const extra = name === "blood" ? " blood-special" : "";
        const label = name === "blood" ? "🩸 native" : cat;
        return `<div class="module-pill${extra}"><span>$${name}</span><span class="module-tag">${label}</span></div>`;
      })
      .join("");
  };

  const searchInput = document.getElementById("module-search");
  if (searchInput) {
    searchInput.addEventListener("input", (e) => {
      query = e.target.value.trim().toLowerCase();
      renderModules();
    });
  }

  document.querySelectorAll("[data-modcat]").forEach((btn) => {
    btn.addEventListener("click", () => {
      activeCat = btn.getAttribute("data-modcat") || "all";
      document.querySelectorAll("[data-modcat]").forEach((b) => b.classList.remove("active"));
      btn.classList.add("active");
      renderModules();
    });
  });

  renderModules();
}
