# AI agent game smoke test

This opt-in test runs a unit-test build of TG against the real agent and its deterministic mock
provider. Use only a disposable game deployment, synthetic data and the fixture's test-only token;
never connect a production game or credentials. The normal game build does not include the driver.

The driver waits for the real subsystem's initial tick, sends a crew radio message through a
headset and telecomms, and verifies the response reaches that headset. It then tests connection
failure, recovery, malformed tick responses, event restoration and a second radio response. The
runner checks that the provider observed both radio events and their successful action results on
later ticks of the same round. It also requires a passing smoke test and the game's runtime-free
`clean_run.lk` sentinel. Phase and overall deadlines fail closed.
The first phase has up to 600 seconds for game startup and the initial radio exchange; the
malformed-response phase has 180 seconds for its two failure checks. Other phase waits have
90 seconds each. All waits are capped by the overall `--timeout` (default 3000 seconds).

The CI job `.github/workflows/ai_agent_smoke.yml` uses the compiled CI artifact, Delta Station and
the agent fixture pinned in that workflow. It starts the fixture's Compose services with loopback
ports, creates a disposable game deployment, runs the test, preserves game diagnostics and tears
down the containers. See that workflow for the BYOND, rust-g, Dreamluau, database and deployment
setup needed to run it locally.

Once those prerequisites are prepared and the agent and mock provider are listening on loopback,
invoke the runner against the disposable deployment:

```sh
python3 tools/ai_agent_smoke/run_smoke.py \
  --game-dir ai_smoke_test \
  --agent-url http://127.0.0.1:8000 \
  --provider-url http://127.0.0.1:8080
```

The runner supplies `AI_AGENT_SMOKE=1`, the test token and the integration configuration only to
that game, and restores the deployment's original config on exit. The deployment's
`data/ai_agent_smoke` directory must not already exist. The runner does not start or clean up
external services; the CI workflow owns their lifecycle.

## Fault proxy

The runner starts `fault_proxy.py` on loopback and atomically changes its mode between phases:

- `forward` forwards `/reset` and `/tick` to the real test agent.
- `unavailable` closes connections without an HTTP response.
- `malformed` returns invalid JSON for `/tick` and forwards `/reset`.

Missing or invalid mode files return HTTP 503; upstream connection failures return HTTP 502.
Only the content type and bearer authorization headers are forwarded. The proxy does not log
request bodies or headers. `GET /status` returns per-mode, per-path in-flight and completed request
counts, without request data. These are transport observations, not proof that the game processed a
response; the driver also checks subsystem retry, lock release and recovery. A mode change cannot
alter a request already assigned to an earlier mode.

Run the tooling tests with:

```sh
python3 -m unittest discover -s tools/ai_agent_smoke -p 'test_*.py'
```
