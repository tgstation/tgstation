# Copilot instructions

## Project context

The AI integration spans `flashdim/tgstation` (DM bridge, perception, actions and config) and
`flashdim/tgstation-agent` (agent service, model integration and protocol). Work is tracked under
the [integration epic](https://github.com/flashdim/tgstation-agent/issues/3) and
[project board](https://github.com/users/flashdim/projects/4).
Before starting an issue, check its parent, sub-issues, blockers and related pull requests.

## Architecture and security

- BYOND initiates outbound HTTP only, using the asynchronous `/datum/http_request` wrapper; never
  use blocking HTTP or add an inbound agent port to the game server.
- `SSai_agent` sends ticks and dispatches responses; keep at most one request in flight. Cloud LLM
  APIs are the service default; local inference is optional.
- Treat LLM output and crew text as untrusted. Validate actions and their arguments in DM, including
  target type, lifetime, visibility, game permissions and cooldowns as appropriate. Never treat
  the model's reasoning as authorization.
- Keep credentials out of source control and logs; use environment variables and placeholders.
- Keep fork changes minimal to ease upstream merges. Gate integration behavior behind
  `config/ai_agent.txt`, account for client-less AIs, and register new DM files in `tgstation.dme`.

## AI agent protocol

- `flashdim/tgstation-agent` is the authoritative repository for the AI wire contract and its documentation. Keep the contract in that repository's `docs/protocol.md`, Pydantic models, and generated schemas; do not define a competing contract in this repository.
- Before changing the AI tick payload or response handling here, coordinate with the protocol owner and follow the agreed service schema and compatibility policy. Update the TG serializer and its tests to match; do not send new fields until the service accepts them.
- Preserve the existing single-in-flight asynchronous transport and request-size limits when changing serialization.

## AI agent modularity

- Keep AI agent functionality modular and minimize changes to non-AI-agent files to preserve upstream code integrity. Prefer agent-specific types and integration points over changes to shared upstream behavior.
## Conventions

- Use Conventional Commits for commits and pull request titles: `<type>(<scope>): <description>`
  with `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore` or `revert`.
- Follow the repository's contributor guidance, existing code conventions and pull request template.
  Add focused tests for changed behavior.
- Copilot customizations live under `.github/`: agents use `.agent.md`, prompts use `.prompt.md`,
  and skills use `.github/skills/<name>/SKILL.md`. Use `user-invokable` and
  `disable-model-invocation` rather than the deprecated `infer`.
- Use ATX headings and language-tagged fenced code blocks in Markdown. Keep lines under 120 characters
  where practical; shell scripts use `set -e`.
