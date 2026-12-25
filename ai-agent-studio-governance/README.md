# AI Agent Studio Governance & Multi-Agent Quality Gates

Production orchestration templates, automated pre-delivery guard scripts (`agent-guard.mjs`), structured handoff state cards, and CLI automation skills designed for multi-agent software engineering workflows across **Antigravity** and **Claude Code**.

## Included Modules

```
ai-agent-studio-governance/
├── starter-agents/
│   ├── agents/
│   │   ├── principal-architect.md      # System design & invariant specification agent
│   │   ├── bespoke-ui-engineer.md      # Anti-clone design-system & accessibility agent
│   │   └── cross-model-verifier.md     # Independent adversarial QA & regression verifier
│   ├── scripts/agent-guard.mjs         # Automated pre-completion lint & safety hook
│   ├── hooks.json                      # Agent lifecycle hook definitions
│   └── mcp_config.template.json        # Scoped read-only MCP baseline config
├── checklists/
│   └── SEO_GEO_SECURITY_BASELINE.md    # Go-live security headers, CWV, JSON-LD & GEO gate
├── templates/                          # Structured handoff & quality scorecard templates
└── skills/transcribe-call/             # Gemini API automated audio transcription & structured notes CLI
```

## Philosophy

Autonomous coding agents degrade over long sessions unless constrained by **role separation** (builder vs. adversarial verifier), **compact `PROJECT_STATE.md` milestone handoffs**, and **deterministic exit hooks** that block completion claims until build, lint, and security assertions pass.

## License

MIT License.
