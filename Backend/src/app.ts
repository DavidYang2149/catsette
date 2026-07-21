import Fastify from "fastify";
import cors from "@fastify/cors";
import multipart from "@fastify/multipart";
import rateLimit from "@fastify/rate-limit";
import { AppError, type MemoryAnalyzer } from "./schema.js";

const IMAGE_LIMIT = 8 * 1024 * 1024;
const AUDIO_LIMIT = 10 * 1024 * 1024;
const imageMimes = new Set(["image/jpeg", "image/png"]);
const audioMimes = new Set(["audio/mp4", "audio/m4a", "audio/x-m4a"]);

export async function buildApp(analyzer: MemoryAnalyzer) {
  const app = Fastify({ logger: { redact: ["req.headers.authorization", "req.body"] }, bodyLimit: 20 * 1024 * 1024 });
  await app.register(cors, { origin: process.env.ALLOWED_ORIGIN ?? false });
  await app.register(rateLimit, { max: 10, timeWindow: "10 minutes", keyGenerator: request => String(request.headers["x-installation-id"] ?? request.ip) });
  await app.register(multipart, { limits: { files: 2, fields: 2, fileSize: AUDIO_LIMIT } });

  app.get("/health", async () => ({ ok: true }));

  app.post("/v1/memories/analyze", async (request, reply) => {
    try {
      if (!request.isMultipart()) throw new AppError("INVALID_INPUT", "multipart 사진과 음성이 필요해요.", 400);
      let photo: { data: Buffer; mime: string } | undefined;
      let audio: { data: Buffer; mime: string; filename: string } | undefined;
      let locale: string | undefined;
      for await (const part of request.parts()) {
        if (part.type === "field") {
          if (part.fieldname === "locale") locale = String(part.value).slice(0, 20);
          continue;
        }
        const data = await part.toBuffer();
        if (part.fieldname === "photo") photo = { data, mime: part.mimetype };
        if (part.fieldname === "audio") audio = { data, mime: part.mimetype, filename: part.filename || "memory.m4a" };
      }
      if (!photo || !audio) throw new AppError("INVALID_INPUT", "사진과 음성이 모두 필요해요.", 400);
      if (!imageMimes.has(photo.mime)) throw new AppError("INVALID_INPUT", "JPEG 또는 PNG 사진만 사용할 수 있어요.", 415);
      if (!audioMimes.has(audio.mime)) throw new AppError("INVALID_INPUT", "M4A 음성만 사용할 수 있어요.", 415);
      if (photo.data.byteLength > IMAGE_LIMIT) throw new AppError("IMAGE_TOO_LARGE", "사진이 너무 커요.", 413);
      if (audio.data.byteLength > AUDIO_LIMIT) throw new AppError("AUDIO_TOO_LARGE", "녹음이 너무 커요.", 413);
      return await analyzer.analyze({ photo: photo.data, photoMime: photo.mime, audio: audio.data, audioMime: audio.mime, audioFilename: audio.filename, locale });
    } catch (error) {
      const known = error instanceof AppError ? error : new AppError("INTERNAL_ERROR", "서버에서 기억을 정리하지 못했어요.", 500);
      return reply.code(known.status).send({ error: { code: known.code, message: known.message } });
    }
  });

  return app;
}
