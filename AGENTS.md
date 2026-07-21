# Repository Instructions

## Structure
- `Catsette/App`: app entry and dependency composition
- `Catsette/Core`: models, persistence, audio, networking, utilities
- `Catsette/DesignSystem`: tokens and reusable cassette/cat views
- `Catsette/Features`: library, create flow, detail
- `Backend`: Fastify TypeScript API
- `docs`: architecture and submission material

## Commands
- iOS build/test: use XcodeBuildMCP with `Catsette.xcodeproj`, scheme `Catsette`.
- Backend: `cd Backend && npm test && npm run typecheck && npm run build`.

## Rules
- Prefer SwiftUI and Apple frameworks; do not add iOS packages.
- Keep views, state, persistence, audio and networking separate.
- Use Swift concurrency and inject protocols for tests/previews.
- Never commit API keys, `.env`, private photos, voice recordings, or production URLs.
- Never log uploaded media, transcripts, or model response bodies.
- Avoid destructive Git and filesystem commands.
- Done means no placeholder crashes/TODOs, build and tests pass, and error recovery preserves selected inputs.
