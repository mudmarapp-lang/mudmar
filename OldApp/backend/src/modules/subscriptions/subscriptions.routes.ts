import { Router } from 'express';

import { authenticate } from '../../middleware/authenticate.js';
import { authorize } from '../../middleware/authorize.js';
import { validateBody } from '../../middleware/validateBody.js';
import * as handlers from './subscriptions.handlers.js';
import {
  SimulateVenueSubscriptionSchema,
  VerifyAccessCodeSchema,
  ActivateSubscriptionSchema,
  RejectSubscriptionSchema,
} from './subscriptions.schemas.js';

const router = Router();

router.post(
  '/',
  authenticate,
  validateBody(SimulateVenueSubscriptionSchema),
  handlers.postCreateSubscription,
);

router.get('/mine', authenticate, handlers.listMySubscriptions);

router.post(
  '/verify',
  authenticate,
  authorize('owner'),
  validateBody(VerifyAccessCodeSchema),
  handlers.postVerifyAccessCode,
);

router.get('/pending', authenticate, authorize('owner', 'admin', 'super_admin'), handlers.getPendingSubscriptions);

router.patch(
  '/activate',
  authenticate,
  authorize('owner', 'admin', 'super_admin'),
  validateBody(ActivateSubscriptionSchema),
  handlers.patchActivateSubscription,
);

router.patch(
  '/reject',
  authenticate,
  authorize('owner', 'admin', 'super_admin'),
  validateBody(RejectSubscriptionSchema),
  handlers.patchRejectSubscription,
);

export default router;
