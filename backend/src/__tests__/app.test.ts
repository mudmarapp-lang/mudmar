import request from 'supertest';

import app from '../app';

describe('API foundation', () => {
  it('allows Flutter CDN assets and WebAssembly without enabling JavaScript eval', async () => {
    const res = await request(app).get('/').expect(200);
    const policy = res.headers['content-security-policy'];
    const directives = Object.fromEntries(policy.split(';').map((directive: string) => {
      const [name, ...sources] = directive.trim().split(/\s+/);
      return [name, sources];
    }));
    expect(directives['script-src']).toEqual([
      "'self'", "'wasm-unsafe-eval'", 'https://www.gstatic.com/flutter-canvaskit/',
    ]);
    expect(directives['connect-src']).toEqual([
      "'self'", 'https://www.gstatic.com/flutter-canvaskit/', 'https://fonts.gstatic.com',
    ]);
    expect(directives['font-src']).toContain('https://fonts.gstatic.com');
    expect(directives['default-src']).toEqual(["'self'"]);
    expect(directives['object-src']).toEqual(["'none'"]);
    expect(directives['upgrade-insecure-requests']).toBeUndefined();
  });

  it('GET /api/health returns ok', async () => {
    const res = await request(app).get('/api/health').expect(200);
    expect(res.body).toEqual({ status: 'ok' });
  });

  it('returns Arabic notFound by default', async () => {
    const res = await request(app).get('/api/does-not-exist').expect(404);
    expect(res.body.error.message).toBe('الصفحة غير موجودة');
  });

  it('returns English notFound when Accept-Language is en', async () => {
    const res = await request(app)
      .get('/api/missing')
      .set('Accept-Language', 'en-US')
      .expect(404);
    expect(res.body.error.message).toBe('Page not found');
  });

  it('error handler uses Arabic server message by default', async () => {
    const res = await request(app).get('/api/test-boom').expect(500);
    expect(res.body.error.message).toBe('حدث خطأ في الخادم');
  });

  it('error handler uses English server message when Accept-Language is en', async () => {
    const res = await request(app)
      .get('/api/test-boom')
      .set('Accept-Language', 'en')
      .expect(500);
    expect(res.body.error.message).toBe('Internal server error');
  });

  it('serves Swagger UI at /api/docs', async () => {
    const res = await request(app).get('/api/docs/').expect(200);
    expect(res.text).toContain('swagger');
  });
});
