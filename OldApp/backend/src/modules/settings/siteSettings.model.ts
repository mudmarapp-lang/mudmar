import mongoose, { Schema } from 'mongoose';

import { bilingualStringOptional } from '../../lib/mongooseBilingual.js';

const SiteSettingsSchema = new Schema(
  {
    maintenanceMode: { type: Boolean, default: false },
    allowRegistration: { type: Boolean, default: true },
    reviewsRequireModeration: { type: Boolean, default: false },
    defaultLanguage: { type: String, enum: ['ar', 'en'], default: 'ar' },
    announcementBanner: { type: bilingualStringOptional },
    paymentsEnabled: { type: Boolean, default: true },
    paymentMethods: {
      type: {
        cashOnArrival: { type: Boolean, default: true },
        whatsapp: { type: Boolean, default: true },
        online: { type: Boolean, default: false },
      },
      default: { cashOnArrival: true, whatsapp: true, online: false },
    },
  },
  { timestamps: true },
);

export const SiteSettings =
  mongoose.models.SiteSettings ?? mongoose.model('SiteSettings', SiteSettingsSchema);
