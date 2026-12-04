# Copilot instructions

## AI agent protocol

- `flashdim/tgstation-agent` is the authoritative repository for the AI wire contract and its documentation. Keep the contract in that repository's `docs/protocol.md`, Pydantic models, and generated schemas; do not define a competing contract in this repository.
- Before changing the AI tick payload or response handling here, coordinate with the protocol owner and follow the agreed service schema and compatibility policy. Update the TG serializer and its tests to match; do not send new fields until the service accepts them.
- Preserve the existing single-in-flight asynchronous transport and request-size limits when changing serialization.

## AI agent modularity

- Keep AI agent functionality modular and minimize changes to non-AI-agent files to preserve upstream code integrity. Prefer agent-specific types and integration points over changes to shared upstream behavior.
