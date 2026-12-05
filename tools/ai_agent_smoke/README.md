# AI agent smoke fault proxy

This test-only proxy is a building block for flashdim/tgstation-agent#86. It does **not** drive
the game or establish end-to-end coverage. Run it only on an isolated test network, with synthetic
data and a test-only bearer token; never point a production game or credentials at it.

Create a shared mode file containing `forward`, then run:

```sh
python3 tools/ai_agent_smoke/fault_proxy.py \
  --listen 0.0.0.0 --port 8081 \
  --upstream http://tgstation-agent:8000 --mode-file /smoke/mode
```

Configure the test game's `AI_AGENT_URL` to point to this proxy. Replace the mode file atomically
between phases:

- `forward` forwards `/reset` and `/tick` to the real test agent.
- `unavailable` closes connections without an HTTP response.
- `malformed` returns invalid JSON for `/tick` and forwards `/reset`.

Missing or invalid mode files return HTTP 503; upstream connection failures return HTTP 502.
Only the content type and bearer authorization headers are forwarded. The proxy does not log
request bodies or headers. The upstream timeout defaults to 15 seconds; align it with the test
agent's generation deadline and the game's HTTP timeout. The external runner must coordinate
phase changes with the game's in-flight request and enforce its own deadlines; a phase change
cannot alter an existing request.

Run the proxy tests with:

```sh
python3 -m unittest discover -s tools/ai_agent_smoke -p 'test_*.py'
```

The opt-in game driver, observation of actual radio execution and subsequent action results,
runtime detection, orchestration, and CI integration remain outstanding.
