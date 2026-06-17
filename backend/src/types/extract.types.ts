export type ExtractionStrategy =
  | 'direct_url'
  | 'html_parse'
  | 'ytdlp'
  | 'ytdlp_with_cookies'
  | 'blocked';

/** Header names allowed to be replayed by the client. */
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
  size: number | null;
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

export interface ExtractJobData {
  url: string;
  host: string;
  strategy: ExtractionStrategy;
  cookies?: string;
  referer?: string;
  userAgent?: string;
}
