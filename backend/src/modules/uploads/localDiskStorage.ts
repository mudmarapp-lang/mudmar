import { mkdir } from 'node:fs/promises';
import { resolve, join } from 'node:path';

import { getEnv } from '../../config/env.js';

export function resolveUploadRoot(): string {
  return resolve(getEnv().UPLOAD_DIR);
}

export async function ensureUploadDirs(): Promise<void> {
  await mkdir(join(resolveUploadRoot(), 'listings'), { recursive: true });
}
