import { z } from 'zod';

const envSchema = z.object({
  PORT: z.coerce.number().int().positive().default(3000),
  NODE_ENV: z.enum(['development', 'test', 'production']).default('production'),
  REDIS_URL: z.string().min(1).default('redis://localhost:6379'),
  FIREBASE_PROJECT_ID: z.string().optional(),
  FIREBASE_CLIENT_EMAIL: z.string().optional(),
  FIREBASE_PRIVATE_KEY: z.string().optional(),
  YTDLP_PATH: z.string().min(1).default('/usr/local/bin/yt-dlp'),
  FFMPEG_PATH: z.string().min(1).default('/usr/bin/ffmpeg'),
  APP_CURRENT_VERSION: z.string().min(1).default('1.0.0'),
  APP_CHECK_DISABLED: z
    .enum(['true', 'false'])
    .default('false')
    .transform((v) => v === 'true'),
  EXTRACTOR_BUNDLE_URL: z.string().url().optional(),
  // FIXED: CORS allowed origins (comma-separated)
  ALLOWED_ORIGINS: z
    .string()
    .optional()
    .transform((s) => s?.split(',').map(o => o.trim()).filter(Boolean)),
});

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
  const keys = parsed.error.issues.map((i) => i.path.join('.')).join(', ');
  throw new Error(`Invalid environment configuration. Check: ${keys}`);
}

export const env = parsed.data;
export type Env = typeof env;
