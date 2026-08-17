import { SiteSettings } from './siteSettings.model.js';

export type SiteSettingsDto = {
  maintenanceMode: boolean;
  allowRegistration: boolean;
  reviewsRequireModeration: boolean;
  defaultLanguage: 'ar' | 'en';
  announcementBanner?: { ar?: string; en?: string };
  paymentsEnabled: boolean;
  paymentMethods: {
    cashOnArrival: boolean;
    whatsapp: boolean;
    online: boolean;
  };
  updatedAt: string;
};

function toDto(doc: {
  maintenanceMode?: boolean;
  allowRegistration?: boolean;
  reviewsRequireModeration?: boolean;
  defaultLanguage?: string;
  announcementBanner?: { ar?: string; en?: string };
  paymentsEnabled?: boolean;
  paymentMethods?: { cashOnArrival?: boolean; whatsapp?: boolean; online?: boolean };
  updatedAt?: Date | string;
}): SiteSettingsDto {
  return {
    maintenanceMode: Boolean(doc.maintenanceMode),
    allowRegistration: doc.allowRegistration !== false,
    reviewsRequireModeration: Boolean(doc.reviewsRequireModeration),
    defaultLanguage: doc.defaultLanguage === 'en' ? 'en' : 'ar',
    announcementBanner: doc.announcementBanner,
    paymentsEnabled: doc.paymentsEnabled !== false,
    paymentMethods: {
      cashOnArrival: doc.paymentMethods?.cashOnArrival !== false,
      whatsapp: doc.paymentMethods?.whatsapp !== false,
      online: Boolean(doc.paymentMethods?.online),
    },
    updatedAt:
      doc.updatedAt instanceof Date ? doc.updatedAt.toISOString() : String(doc.updatedAt ?? ''),
  };
}

export async function getOrCreateSiteSettings(): Promise<SiteSettingsDto> {
  let doc = await SiteSettings.findOne().lean();
  if (!doc) {
    const created = await SiteSettings.create({});
    doc = created.toObject();
  }
  return toDto(doc as Parameters<typeof toDto>[0]);
}

export async function patchSiteSettings(body: Partial<{
  maintenanceMode: boolean;
  allowRegistration: boolean;
  reviewsRequireModeration: boolean;
  defaultLanguage: 'ar' | 'en';
  announcementBanner: { ar?: string; en?: string } | null;
  paymentsEnabled: boolean;
  paymentMethods: {
    cashOnArrival: boolean;
    whatsapp: boolean;
    online: boolean;
  };
}>): Promise<SiteSettingsDto> {
  let doc = await SiteSettings.findOne();
  if (!doc) {
    doc = await SiteSettings.create({});
  }
  if (body.maintenanceMode !== undefined) doc.maintenanceMode = body.maintenanceMode;
  if (body.allowRegistration !== undefined) doc.allowRegistration = body.allowRegistration;
  if (body.reviewsRequireModeration !== undefined) {
    doc.reviewsRequireModeration = body.reviewsRequireModeration;
  }
  if (body.defaultLanguage !== undefined) doc.defaultLanguage = body.defaultLanguage;
  if (body.announcementBanner !== undefined) {
    doc.announcementBanner =
      body.announcementBanner === null ? undefined : body.announcementBanner;
  }
  if (body.paymentsEnabled !== undefined) {
    doc.paymentsEnabled = body.paymentsEnabled;
  }
  if (body.paymentMethods !== undefined) {
    doc.paymentMethods = {
      cashOnArrival: body.paymentMethods.cashOnArrival,
      whatsapp: body.paymentMethods.whatsapp,
      online: body.paymentMethods.online,
    };
  }
  await doc.save();
  return toDto(doc.toObject());
}

export async function getPublicSiteSettings(): Promise<{
  maintenanceMode: boolean;
  announcementBanner?: { ar?: string; en?: string };
  paymentsEnabled: boolean;
  paymentMethods: {
    cashOnArrival: boolean;
    whatsapp: boolean;
    online: boolean;
  };
}> {
  const s = await getOrCreateSiteSettings();
  return {
    maintenanceMode: s.maintenanceMode,
    announcementBanner: s.announcementBanner,
    paymentsEnabled: s.paymentsEnabled,
    paymentMethods: s.paymentMethods,
  };
}

export async function reviewsRequireModeration(): Promise<boolean> {
  const s = await getOrCreateSiteSettings();
  return s.reviewsRequireModeration;
}
