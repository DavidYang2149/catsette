import { describe, expect, it } from "vitest";
import { buildApp } from "../src/app.js";
import type { MemoryAnalyzer } from "../src/schema.js";

const analyzer: MemoryAnalyzer = {
  async analyze() {
    return { transcript: "기억", title: "여름", summary: "함께 웃었던 날", approximateDate: null, place: null, people: [], tags: ["가족", "여름"], followUpQuestion: "누가 가장 먼저 웃었나요?", languageCode: "ko" };
  }
};

describe("CATSETTE API", () => {
  it("reports health", async () => {
    const app = await buildApp(analyzer);
    const response = await app.inject({ method: "GET", url: "/health" });
    expect(response.statusCode).toBe(200);
    expect(response.json()).toEqual({ ok: true });
    await app.close();
  });

  it("rejects missing media without leaking content", async () => {
    const app = await buildApp(analyzer);
    const response = await app.inject({ method: "POST", url: "/v1/memories/analyze", payload: {} });
    expect(response.statusCode).toBe(400);
    expect(response.json().error.code).toBe("INVALID_INPUT");
    await app.close();
  });
});
