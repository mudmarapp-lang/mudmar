import { mkdtemp, readFile, readdir, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import express from 'express';
import multer from 'multer';
import request from 'supertest';
import sharp from 'sharp';

import { loadEnv, resetEnvCache } from '../config/env.js';
import { errorHandler } from '../middleware/errorHandler.js';
import { postListingImage } from '../modules/uploads/upload.handlers.js';

describe('local image storage', () => {
  let directory: string;
  const app = express();
  app.post('/image', multer().single('file'), postListingImage);
  app.use(errorHandler);

  beforeEach(async () => {
    directory = await mkdtemp(join(tmpdir(), 'mudmar-image-'));
    loadEnv({ UPLOAD_DIR: directory, PUBLIC_UPLOAD_BASE_URL: '' });
  });

  afterEach(async () => {
    await rm(directory, { recursive: true, force: true });
    resetEnvCache();
  });

  it('converts an image to WebP and returns a matching local URL and alt text', async () => {
    const png = await sharp({ create: {
      width: 32, height: 16, channels: 3, background: '#336699',
    } }).png().toBuffer();
    const response = await request(app).post('/image')
      .field('altAr', 'صورة').field('altEn', 'Photo')
      .attach('file', png, 'photo.png').expect(201);
    expect(response.body.image.url).toBe(`/uploads/${response.body.image.publicId}`);
    expect(response.body.image.publicId).toMatch(/^listings\/[0-9a-f-]{36}\.webp$/);
    expect(response.body.image.alt).toEqual({ ar: 'صورة', en: 'Photo' });
    const saved = await readFile(join(directory, response.body.image.publicId));
    expect(await sharp(saved).metadata()).toMatchObject({ format: 'webp', width: 32, height: 16 });
  });

  it('rejects invalid image data without writing files', async () => {
    await request(app).post('/image')
      .attach('file', Buffer.from('invalid image'), 'fake.png').expect(400);
    expect(await readdir(directory)).toEqual([]);
  });

  it('rejects requests without a file', async () => {
    await request(app).post('/image').expect(400);
  });
});
