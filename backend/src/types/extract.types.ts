// Strategy is now a string, as it's dynamically reported by the module.
export type ExtractionStrategy = string;

/** Header names allowed to be replayed by the client. */
// ... (rest of the file is unchanged)
export const REPLAY_HEADER_WHITELIST = [
  'authorization',
  'cookie',
  'referer',
  'origin',
  'user-agent',
  'x-csrf-token',
  'x-xsrf-token',
  'x-auth-token',
] as const;

export type ReplayHeaderName = (typeof REPLAY_HEADER_WHITELIST)[number];

export interface ExtractFormat {
  quality: string;
  ext: string;
  url: string;
  size?: number | null;
  isHLS: boolean;
  replayHeaders?: Partial<Record<ReplayHeaderName, string>>;
  signatureExpiry?: string;
}

export interface ExtractPayload {
  title: string;
  thumbnail: string | null;
  duration: number | null;
  strategy: ExtractionStrategy;
  formats: ExtractFormat[];
}

// Job data carries an optional strategy hint. If omitted the router falls back to html_parse.
export interface ExtractJobData {
  url: string;
  host: string;
  /**
   * Optional strategy hint. If omitted the router falls back to html_parse.
   */
  strategy?: ExtractionStrategy;
  cookies?: string;
  referer?: string;
  userAgent?: string;
}
