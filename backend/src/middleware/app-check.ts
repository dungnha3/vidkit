import type { FastifyReply, FastifyRequest } from 'fastify';
import { env } from '../config/env.js';
import { errorResponse } from '../types/api.types.js';
import { logger } from '../logger.js';

let appCheckVerifier: ((token: string) => Promise<void>) | null = null;

/**
 * Lazily initialise firebase-admin App Check. If credentials are missing or
 * APP_CHECK_DISABLED=true (local dev), verification is skipped with a warning.
 */
async function getVerifier(): Promise<((token: string) => Promise<void>) | null> {
  if (env.APP_CHECK_DISABLED) return null;
  if (appCheckVerifier) return appCheckVerifier;
  if (!env.FIREBASE_PROJECT_ID || !env.FIREBASE_CLIENT_EMAIL || !env.FIREBASE_PRIVATE_KEY) {
    logger.warn({ event: 'app_check_unconfigured' });
    return null;
  }

  const { initializeApp, cert, getApps } = await import('firebase-admin/app');
  const { getAppCheck } = await import('firebase-admin/app-check');

  if (getApps().length === 0) {
    initializeApp({
      credential: cert({
        projectId: env.FIREBASE_PROJECT_ID,
        clientEmail: env.FIREBASE_CLIENT_EMAIL,
        privateKey: env.FIREBASE_PRIVATE_KEY.replace(/\\n/g, '\n'),
      }),
    });
  }

  appCheckVerifier = async (token: string) => {
    await getAppCheck().verifyToken(token);
  };
  return appCheckVerifier;
}

export async function verifyAppCheck(req: FastifyRequest, reply: FastifyReply): Promise<void> {
  const verifier = await getVerifier();
  if (!verifier) return; // disabled or unconfigured (dev only)

  const token = req.headers['x-firebase-appcheck'];
  if (typeof token !== 'string' || token.length === 0) {
    await reply
      .code(401)
      .send(errorResponse('APP_CHECK_FAILED', 'Missing App Check token.'));
    return;
  }

  try {
    await verifier(token);
  } catch {
    await reply
      .code(401)
      .send(errorResponse('APP_CHECK_FAILED', 'Invalid App Check token.'));
  }
}
