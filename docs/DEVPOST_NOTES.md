# Devpost Notes

## Project

- Name: CATSETTE
- Tagline: One photo, one voice, one memory tape.
- Track: Apps for Your Life
- Technologies: SwiftUI, SwiftData, AVFoundation, PhotosUI, Fastify, OpenAI Responses API, GPT-5.6, gpt-4o-transcribe, Codex

## Description

Photos show what a moment looked like, but rarely preserve how we remember it. CATSETTE pairs one photo with up to sixty seconds of the user's own voice and turns them into a tactile digital cassette. Side A always keeps the original recording. Side B contains liner notes structured by GPT-5.6: a faithful title and summary, cautiously supported context, and exactly one warm question about something the photo cannot reveal. The user reviews everything before saving. CATSETTE does not invent or replace a memory—the voice remains the source of truth, while a small cat mascot makes reflection feel gentle and approachable.

## OpenAI usage

The Backend first transcribes the AAC recording with `gpt-4o-transcribe`. It then sends only the transcript and the user-selected, EXIF-stripped image to the GPT-5.6 Responses API. Structured Outputs enforce the data contract. The archivist prompt prohibits identity, sensitive-attribute, exact-date and exact-place guessing. Requests use `store: false`; the server does not retain media or content logs.

## What makes it different

CATSETTE is not a photo caption generator or chatbot. The original voice has a permanent, playable Side A. AI is constrained to archival organization and one missing-context question on Side B. The cassette reels, side switch and cat states are functional representations of recording, processing and playback.
