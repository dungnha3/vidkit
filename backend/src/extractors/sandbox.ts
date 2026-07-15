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

  const sandbox = {
    console: { log: (...args: unknown[]) => ctx.log('info', args.join(' ')) },
    Buffer,
    setTimeout,
    clearTimeout,
    Promise,
  };

  const context = vm.createContext(sandbox);

  // Wrap the module pattern
  const wrapper = [
    `const module = { exports: {} };`,
    decodedScript,
    `const extractFn = module.exports.extract;`,
    `if (typeof extractFn !== 'function') throw new Error('Extractor module must export an "extract" function.');`,
    `(async () => {`,
    `  try {`,
    `    const result = await extractFn(${JSON.stringify(jobData.url)}, {`,
    `      jobData: ${JSON.stringify(jobData)},`,
    `      http: ctx.http,`,
    `      cheerio: ctx.cheerio,`,
    `      runYtdlp: ctx.runYtdlp,`,
    `      log: ctx.log,`,
    `    });`,
    `    context.__result = result;`,
    `  } catch (e) {`,
    `    context.__result = { __error: e.message || String(e) };`,
    `  }`,
    `})()`,
  ].join('\n');

  // Provide context tools via sandbox
  sandbox['ctx'] = ctx;
  sandbox['context'] = sandbox;

  try {
    const script = new vm.Script(wrapper, { timeout: 40_000 });
    script.runInContext(context, { timeout: 40_000 });

    // Wait for async to complete (poor man's await)
    await new Promise(resolve => setTimeout(resolve, 200));

    const result = sandbox['context']['__result'] as Record<string, unknown>;
    if (!result) throw new Error('Extractor returned no result.');
    if (result.__error) throw new Error(result.__error as string);
    return result as unknown as ExtractPayload;
  } catch (err) {
    throw err instanceof Error ? err : new Error(String(err));
  }
}
