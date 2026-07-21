# Architecture

## Data flow

`PhotosPicker → PhotoProcessor → Staging`과 `AVAudioRecorder → Staging`이 로컬 입력을 준비합니다. 사용자가 명시적으로 전송하면 `CatsetteAPIClient`가 multipart 요청을 Backend에 보냅니다. Backend는 음성을 전사한 뒤 전사문과 사진을 Responses API에 전달하고 Zod Structured Output을 반환합니다. 사용자가 검토한 결과만 SwiftData와 Application Support에 저장합니다.

## Boundaries

- View는 기능별 Store를 관찰하며 파일·오디오·네트워크 구현을 직접 알지 않습니다.
- `MemoryAnalyzing`, `AudioRecording`, `AudioPlaying`, `FileStoring`, `MemoryPersisting` protocol로 테스트 대역을 주입합니다.
- SwiftData는 메타데이터와 상대 경로만 저장합니다. 바이너리는 `Media`, 미완성 파일은 `Staging`에 둡니다.
- Backend는 OpenAI SDK를 `MemoryAnalyzer` 뒤에 격리하고 테스트에서 stub으로 대체합니다.

## Failure recovery

분석 취소·오프라인·429·서버 오류에서 선택한 사진과 녹음은 현재 생성 세션에 유지됩니다. 저장 중 실패하면 먼저 만든 사진 파일을 롤백합니다. 앱 시작 시 이전 staging 파일을 정리합니다.
