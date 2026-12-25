# Adil Hizmet — Zero-Dependency B2B Service & Milestone Workflow Sandbox

Dependency-free **Node.js 24 + native TypeScript** local simulation environment modeling B2B digital service procurement, structured brief scoping, milestone escrow state transitions, and dispute-prevention acceptance criteria using 100% synthetic actor profiles.

## Architectural Highlights

- **Zero External Runtime Dependencies:** Runs natively on Node.js 24 (`server.ts`) without third-party npm supply-chain bloat or external database services.
- **Deterministic State Machine:** Models buyer/provider role switching, scope-freeze checkpoints, deliverable verification, and audit logging locally on `127.0.0.1`.
- **Privacy-by-Design:** Strictly synthetic fixture data (`fixtures/deney.json`); zero outbound network requests, telemetry, or real PII.

## Running Locally

Requires **Node.js 24+**:

```bash
# Windows
Baslat.cmd

# macOS / Linux
./Baslat.command
```

## License

MIT License.
