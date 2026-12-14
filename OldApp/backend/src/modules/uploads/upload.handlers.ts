import { randomUUID } from 'node:crypto';
import { writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import type { RequestHandler } from 'express';
import sharp from 'sharp';

import { getEnv } from '../../config/env.js';
import { tRes } from '../../lib/i18nHttp.js';
import { httpError } from '../../middleware/errorHandler.js';
import { ensureUploadDirs, resolveUploadRoot } from './localDiskStorage.js';

export const postListingImage: RequestHandler = (req, res, next) => {
  void (async () => {
    if (!req.file) throw httpError(400, tRes(res, 'validationError'));

    let image: Buffer;
    try {
      image = await sharp(req.file.buffer, { limitInputPixels: 40_000_000 })
        .rotate()
        .resize({ width: 1920, height: 1920, fit: 'inside', withoutEnlargement: true })
        .webp({ quality: 85 })
        .toBuffer();
    } catch {
      throw httpError(400, tRes(res, 'validationError'));
    }

    await ensureUploadDirs();
    const publicId = `listings/${randomUUID()}.webp`;
    await writeFile(join(resolveUploadRoot(), publicId), image, { flag: 'wx' });
    const base = (getEnv().PUBLIC_UPLOAD_BASE_URL ?? '').replace(/\/$/, '');
    res.status(201).json({
      image: {
        url: `${base}/uploads/${publicId}`,
        publicId,
        alt: {
          ar: typeof req.body.altAr === 'string' ? req.body.altAr.trim() : '',
          en: typeof req.body.altEn === 'string' ? req.body.altEn.trim() : '',
        },
      },
    });
  })().catch(next);
};
