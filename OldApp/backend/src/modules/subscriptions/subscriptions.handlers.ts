import type { Request, Response } from 'express';

import { tRes } from '../../lib/i18nHttp.js';
import { httpError } from '../../middleware/errorHandler.js';
import * as subscriptionsService from './subscriptions.service.js';
import { ActivateSubscriptionSchema, RejectSubscriptionSchema } from './subscriptions.schemas.js';

function asyncHandler(
  fn: (req: Request, res: Response) => Promise<void>,
): (req: Request, res: Response, next: (err: unknown) => void) => void {
  return (req, res, next) => {
    void fn(req, res).catch(next);
  };
}

function parsePageLimit(req: Request): { page: number; limit: number } {
  const page = Math.max(1, parseInt(String(req.query.page ?? '1'), 10) || 1);
  const limitRaw = parseInt(String(req.query.limit ?? '20'), 10) || 20;
  const limit = Math.min(50, Math.max(1, limitRaw));
  return { page, limit };
}

export const postCreateSubscription = asyncHandler(async (req, res) => {
  if (!req.user) {
    throw httpError(401, tRes(res, 'unauthorized'));
  }
  const { listingSlug, packageId, paymentMethod, notes } = req.body as {
    listingSlug: string;
    packageId: string;
    paymentMethod: 'cash_on_arrival' | 'whatsapp';
    notes?: string;
  };
  const subscription = await subscriptionsService.createSubscription(
    req.user.id,
    listingSlug,
    packageId,
    paymentMethod,
    notes,
  );
  res.status(201).json({ subscription });
});

export const listMySubscriptions = asyncHandler(async (req, res) => {
  if (!req.user) {
    throw httpError(401, tRes(res, 'unauthorized'));
  }
  const { page, limit } = parsePageLimit(req);
  const result = await subscriptionsService.listMyVenueSubscriptions(req.user.id, page, limit);
  res.json(result);
});

export const postVerifyAccessCode = asyncHandler(async (req, res) => {
  if (!req.user) {
    throw httpError(401, tRes(res, 'unauthorized'));
  }
  const { accessCode, listingId } = req.body as {
    accessCode: string;
    listingId?: string;
  };
  const result = await subscriptionsService.verifyAccessCode(
    req.user.id,
    accessCode,
    listingId,
  );
  res.json(result);
});

export const getPendingSubscriptions = asyncHandler(async (req, res) => {
  if (!req.user) {
    throw httpError(401, tRes(res, 'unauthorized'));
  }
  const listingId = req.query.listingId as string | undefined;
  const isAdmin = req.user.role === 'admin' || req.user.role === 'super_admin';
  const subscriptions = await subscriptionsService.getPendingSubscriptions(req.user.id, isAdmin, listingId);
  res.json({ subscriptions });
});

export const patchActivateSubscription = asyncHandler(async (req, res) => {
  if (!req.user) {
    throw httpError(401, tRes(res, 'unauthorized'));
  }
  const { subscriptionId } = req.body as { subscriptionId: string };
  const isAdmin = req.user.role === 'admin' || req.user.role === 'super_admin';
  const subscription = await subscriptionsService.activateSubscription(req.user.id, subscriptionId, isAdmin);
  res.json({ subscription });
});

export const patchRejectSubscription = asyncHandler(async (req, res) => {
  if (!req.user) {
    throw httpError(401, tRes(res, 'unauthorized'));
  }
  const { subscriptionId } = req.body as { subscriptionId: string };
  const isAdmin = req.user.role === 'admin' || req.user.role === 'super_admin';
  await subscriptionsService.rejectSubscription(req.user.id, subscriptionId, isAdmin);
  res.json({ success: true });
});
