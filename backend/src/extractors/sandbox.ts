import vm from 'node:vm';
import type { ExtractPayload, ExtractJobData } from '../types/extract.types.js';
import { createExtractorContext } from './context.js';

/**
 * Runs an extractor script inside a Node.js VM context.
 * Note: vm.Script does not provide true isolation (unlike isolated-vm),
 * but is reliable for MVP. Upgrade to isolated-vm or worker_threads
 * for production hardening.
 */
export async function runInSandbox(
  script: string,
  jobData: ExtractJobData,
): Promise<ExtractPayload> {
  const decodedScript = Buffer.from(script, 'base64').toString('utf-8');
  const ctx = createExtractorContext(jobData);

  const sandbox: Record<string, any> = {
    console: { log: (...args: unknown[]) => ctx.log('info', args.join(' ')) },
    Buffer,
    setTimeout,
    clearTimeout,
    Promise,
  };

  const context = vm.createContext(sandbox);

  // Wrap the module pattern and return the promise to host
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
  ].join('\n');

  // Provide context tools via sandbox
  sandbox['ctx'] = ctx;

  let timeoutTimer: NodeJS.Timeout | undefined;
  const timeoutPromise = new Promise<never>((_, reject) => {
    timeoutTimer = setTimeout(() => {
      reject(new Error('Sandbox execution timeout'));
    }, 4000);
  });

  try {
    const script = new vm.Script(wrapper);
    const executionPromise = script.runInContext(context);

    const result = await Promise.race([executionPromise, timeoutPromise]);
    if (timeoutTimer) clearTimeout(timeoutTimer);

    if (!result) throw new Error('Extractor returned no result.');

    const rawResult = result as any;
    if (rawResult && rawResult.__error) {
      throw new Error(rawResult.__error);
    }
    return result as ExtractPayload;
  } catch (err) {
    if (timeoutTimer) clearTimeout(timeoutTimer);
    throw err instanceof Error ? err : new Error(String(err));
  }
}
