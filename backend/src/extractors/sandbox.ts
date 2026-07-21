import vm from 'node:vm';
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';
import { fileURLToPath } from 'node:url';
import type { ExtractPayload, ExtractJobData } from '../types/extract.types.js';
import { createExtractorContext } from './context.js';

// Get current file path (works in both TS and compiled JS)
const __filename = fileURLToPath(import.meta.url);

if (!isMainThread) {
  // Worker Thread Execution
  (async () => {
    try {
      const { script, jobData } = workerData as { script: string; jobData: ExtractJobData };
      const decodedScript = Buffer.from(script, 'base64').toString('utf-8');
      const ctx = createExtractorContext(jobData);

      const sandbox: Record<string, unknown> = {
        console: { log: (...args: unknown[]) => ctx.log('info', args.join(' ')) },
        Buffer,
        setTimeout,
        clearTimeout,
        Promise,
        ctx,
      };

      const context = vm.createContext(sandbox);

      const wrapper = [
        `const module = { exports: {} };`,
        decodedScript,
        `const extractFn = module.exports.extract;`,
        `if (typeof extractFn !== 'function') throw new Error('Extractor module must export an "extract" function.');`,
        `(async () => {`,
        `  try {`,
        `    return await extractFn(${JSON.stringify(jobData.url)}, {`,
        `      jobData: ${JSON.stringify(jobData)},`,
        `      http: ctx.http,`,
        `      cheerio: ctx.cheerio,`,
        `      runYtdlp: ctx.runYtdlp,`,
        `      log: ctx.log,`,
        `    });`,
        `  } catch (e) {`,
        `    return { __error: e && (e.message || String(e)) };`,
        `  }`,
        `})()`,
      ].join('\\n');

      const vmScript = new vm.Script(wrapper);
      const result = await vmScript.runInContext(context);
      parentPort?.postMessage({ result });
    } catch (error) {
      parentPort?.postMessage({ error: String(error) });
    }
  })();
}

/**
 * Runs an extractor script safely inside a Worker Thread + VM.
 * This ensures strict isolation, memory limits, and prevents event loop blocking.
 */
export async function runInSandbox(
  script: string,
  jobData: ExtractJobData,
): Promise<ExtractPayload> {
  if (!isMainThread) throw new Error('runInSandbox must be called from the main thread');

  return new Promise((resolve, reject) => {
    const worker = new Worker(__filename, {
      workerData: { script, jobData },
      // Optional resource limits for extra security
      resourceLimits: {
        maxOldGenerationSizeMb: 50, // 50MB RAM limit per extractor
        maxYoungGenerationSizeMb: 10,
      }
    });

    let timeoutTimer: NodeJS.Timeout = setTimeout(() => {
      worker.terminate();
      reject(new Error('Sandbox execution timeout'));
    }, 4000);

    worker.on('message', (message: { result?: Record<string, unknown>; error?: string }) => {
      clearTimeout(timeoutTimer);
      if (message.error) {
        return reject(new Error(message.error));
      }
      const rawResult = message.result;
      if (!rawResult) {
        return reject(new Error('Extractor returned no result.'));
      }
      if (rawResult.__error) {
        return reject(new Error(String(rawResult.__error)));
      }
      resolve(rawResult as unknown as ExtractPayload);
    });

    worker.on('error', (err) => {
      clearTimeout(timeoutTimer);
      reject(err);
    });

    worker.on('exit', (code) => {
      clearTimeout(timeoutTimer);
      if (code !== 0) {
        reject(new Error(`Worker stopped with exit code \${code}`));
      }
    });
  });
}
