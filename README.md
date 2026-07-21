# CATSETTE

> 사진 한 장, 목소리 한 조각.

CATSETTE는 사진 한 장과 최대 60초의 목소리를 디지털 카세트로 보존하는 iOS 앱입니다. Side A에는 사용자의 원음이, Side B에는 GPT-5.6이 정리한 라이너 노트와 고양이의 질문 하나가 담깁니다. AI는 기억을 대신 쓰지 않고 사용자의 목소리를 정리합니다.

## MVP 흐름

1. 사진 한 장을 선택합니다. 앱은 방향을 보정하고 1,600px JPEG로 다시 인코딩해 EXIF를 제거합니다.
2. 그날의 기억을 최대 60초 동안 AAC 음성으로 녹음합니다.
3. 사용자가 개인정보 안내를 확인하고 `고양이에게 들려주기`를 누릅니다.
4. 서버가 `gpt-4o-transcribe`로 전사하고 GPT-5.6 Vision + Structured Outputs로 제목, 요약, 시기, 장소, 사람, 태그와 질문 하나를 만듭니다.
5. 사용자가 결과를 검토·수정한 뒤 기기에 저장합니다.
6. Side A에서 원음을 듣고 Side B에서 라이너 노트를 읽습니다.

## 실행

- 요구사항: Xcode 26+, iOS 17+, Node.js 20+
- iOS: `Catsette.xcodeproj`의 `Catsette` scheme을 실행합니다.
- Debug scheme은 `-CATSETTE_USE_MOCK` 실행 인자로 샘플 분석을 사용하며 화면에 `MOCK`가 표시됩니다. 실제 서버 검증 시 이 인자를 끕니다.
- 서버: `cd Backend && cp .env.example .env`, `OPENAI_API_KEY`를 로컬 `.env`에 넣은 뒤 `npm install && npm run dev`를 실행합니다.
- Release API URL은 실제 HTTPS 주소로 교체해야 하며 저장소에는 키를 넣지 않습니다.

## 검증

```text
iOS: XcodeBuildMCP build_run_sim / test_sim
Backend: npm run typecheck && npm test && npm run build
```

## 개인정보 경계

- 앱은 선택한 사진과 녹음만 명시적 동의 뒤 일시 전송합니다.
- 사진 위치정보를 추출하지 않고 재인코딩으로 EXIF를 제거합니다.
- 서버는 업로드·전사·모델 응답을 저장하거나 내용 로그로 남기지 않습니다.
- 얼굴 인식, 신원 추론, 계정, Analytics, 광고를 사용하지 않습니다.
- OpenAI API 키는 Backend 환경변수에만 존재합니다.

## Codex와 GPT-5.6

Codex는 제품 구조, SwiftUI 카세트·고양이 인터랙션, iOS 저장·오디오 계층, Fastify 서버, 테스트와 문서를 만드는 데 사용했습니다. GPT-5.6은 런타임에서 사진과 전사문을 함께 이해하고 엄격한 JSON Schema로 라이너 노트를 정리하는 핵심 기능입니다.
