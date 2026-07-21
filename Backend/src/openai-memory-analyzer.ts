import OpenAI, { toFile } from "openai";
import { zodTextFormat } from "openai/helpers/zod";
import { ZodError } from "zod";
import { AnalyzeInput, AppError, MemoryAnalyzer, memoryAnalysisSchema, type MemoryAnalysis } from "./schema.js";

const instructions = `You are a careful memory archivist. Your job is to organize a user's spoken memory without inventing facts.
Use the transcript as the primary source and the photo only as supporting context. Never infer identities, sensitive attributes, an exact date, an exact place, or unreadable text. Use null when a date or place is not supported. Preserve the user's language and emotional tone. Produce exactly one warm, specific follow-up question asking about context that cannot be seen in the photo. For grief or other sensitive memories, be gentle and avoid cheerful assumptions.`;

export class OpenAIMemoryAnalyzer implements MemoryAnalyzer {
  constructor(
    private readonly client: OpenAI,
    private readonly analysisModel = process.env.OPENAI_ANALYSIS_MODEL ?? "gpt-5.6",
    private readonly transcriptionModel = process.env.OPENAI_TRANSCRIPTION_MODEL ?? "gpt-4o-transcribe"
  ) {}

  async analyze(input: AnalyzeInput): Promise<MemoryAnalysis> {
    let transcript: string;
    try {
      const file = await toFile(input.audio, input.audioFilename, { type: input.audioMime });
      const result = await this.client.audio.transcriptions.create({
        file,
        model: this.transcriptionModel,
        response_format: "json",
        ...(input.locale ? { language: input.locale.split("-")[0] } : {})
      });
      transcript = result.text.trim();
      if (!transcript) throw new Error("empty transcription");
    } catch {
      throw new AppError("TRANSCRIPTION_FAILED", "목소리를 글로 옮기지 못했어요. 다시 녹음해 주세요.", 502);
    }

    try {
      const imageURL = `data:${input.photoMime};base64,${input.photo.toString("base64")}`;
      const response = await this.client.responses.parse({
        model: this.analysisModel,
        instructions,
        input: [{
          role: "user",
          content: [
            { type: "input_text", text: `Locale: ${input.locale ?? "auto"}\nTranscript:\n${transcript}` },
            { type: "input_image", image_url: imageURL, detail: "high" }
          ]
        }],
        reasoning: { effort: "low" },
        store: false,
        text: { format: zodTextFormat(memoryAnalysisSchema.omit({ transcript: true }), "memory_analysis") }
      });
      if (!response.output_parsed) throw new AppError("INVALID_MODEL_OUTPUT", "정리 결과를 읽지 못했어요.", 502);
      return memoryAnalysisSchema.parse({ transcript, ...response.output_parsed });
    } catch (error) {
      if (error instanceof AppError) throw error;
      if (error instanceof OpenAI.RateLimitError) throw new AppError("RATE_LIMITED", "요청이 많아요. 잠시 뒤 다시 시도해 주세요.", 429);
      if (error instanceof ZodError) throw new AppError("INVALID_MODEL_OUTPUT", "정리 결과를 읽지 못했어요.", 502);
      throw new AppError("ANALYSIS_FAILED", "기억을 정리하지 못했어요. 잠시 뒤 다시 시도해 주세요.", 502);
    }
  }
}
