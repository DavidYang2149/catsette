import { z } from "zod";

export const memoryAnalysisSchema = z.object({
  transcript: z.string().min(1),
  title: z.string().trim().min(1).max(50),
  summary: z.string().trim().min(1).max(240),
  approximateDate: z.string().trim().min(1).nullable(),
  place: z.string().trim().min(1).nullable(),
  people: z.array(z.string().trim().min(1)).max(8),
  tags: z.array(z.string().trim().min(1)).min(2).max(5),
  followUpQuestion: z.string().trim().min(1).max(100),
  languageCode: z.string().trim().min(2).nullable()
});

export type MemoryAnalysis = z.infer<typeof memoryAnalysisSchema>;

export type AnalyzeInput = {
  photo: Buffer;
  photoMime: string;
  audio: Buffer;
  audioMime: string;
  audioFilename: string;
  locale?: string;
};

export interface MemoryAnalyzer {
  analyze(input: AnalyzeInput): Promise<MemoryAnalysis>;
}

export class AppError extends Error {
  constructor(public code: string, message: string, public status = 500) { super(message); }
}
