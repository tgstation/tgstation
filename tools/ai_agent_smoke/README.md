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

## PDA regression coverage

The unit-test build also includes `ai_agent_pda_roundtrip` and `ai_agent_pda_events` in
`code/modules/unit_tests/ai_agent_pda.dm`. These are representative client-less game tests, not live-model tests:
HTTP completion and camera coverage are fixtures, while messenger delivery uses real receivers, a bus, a
processor, a message server and a broadcaster.

The roundtrip test distinguishes:

- A Common request from outside the camera view: the tick contains the displayed name and speech, but no
  crew target. A synthetic response with no action produces neither a dispatch result nor a PDA receipt.
- A visible crew target: a JSON `pda_message` response reaches the real recipient messenger. The test checks
  server logging, stored message text, unread count, receipt signal, holder notification path and the next
  tick's correlated action result.
- An incoming DM to the AI's integrated tablet: receipt enters the bounded event queue, and a synthetic
  response using the observed public messenger reply address reaches the original sender outside camera view.
- Rejection of stale, hidden, unregistered and receiving-disabled targets, and unavailable telecomms.
  Receipt tests also prevent hidden or spoofed notifications from supplying a reply ref.

Incoming PDA notifications use fields already accepted by the authoritative
[agent v1 protocol](https://github.com/flashdim/tgstation-agent/blob/main/docs/protocol.md); no new event type
or directory field is sent. PDA imprints and text remain untrusted observations, not verified crew identities.
Radio names are not reply addresses. Public contact-directory discovery for radio-only requests and model
recipient selection remain coordinated under
[agent issue #143](https://github.com/flashdim/tgstation-agent/issues/143).

Passing these tests proves game-side storage and notification codepaths, not that a human saw or read a
message. The external smoke provider currently exercises radio only; it does not choose PDA recipients.
To validate live PDA behavior, use a disposable deployment with BYOND and the agent service, send both a
Common request and an incoming PDA DM from outside the current view, and correlate tick observations,
returned actions, subsequent action results, message-server logs and recipient chat contents. Do not report
delivery if the game tests or this live exercise could not run.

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
