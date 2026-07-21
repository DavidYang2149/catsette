import OpenAI from "openai";
import { buildApp } from "./app.js";
import { OpenAIMemoryAnalyzer } from "./openai-memory-analyzer.js";

const key = process.env.OPENAI_API_KEY;
if (!key) throw new Error("OPENAI_API_KEY is required");
const app = await buildApp(new OpenAIMemoryAnalyzer(new OpenAI({ apiKey: key })));
const port = Number(process.env.PORT ?? 8787);
await app.listen({ port, host: "0.0.0.0" });

for (const signal of ["SIGINT", "SIGTERM"] as const) {
  process.on(signal, async () => { await app.close(); process.exit(0); });
}
