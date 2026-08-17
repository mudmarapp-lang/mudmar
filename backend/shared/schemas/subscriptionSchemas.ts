import { z } from 'zod';

export const SimulateVenueSubscriptionSchema = z.object({
  listingSlug: z.string().trim().min(1, 'Listing slug is required'),
  packageId: z.string().trim().min(1, 'Package is required'),
  paymentMethod: z.enum(['cash_on_arrival', 'whatsapp'], { required_error: 'Payment method is required' }),
  notes: z.string().trim().optional(),
});

export const VerifyAccessCodeSchema = z.object({
  accessCode: z.string().trim().min(1, 'Access code is required'),
  listingId: z.string().trim().min(1).optional(),
});

export const ActivateSubscriptionSchema = z.object({
  subscriptionId: z.string().trim().min(1, 'Subscription ID is required'),
});

export const RejectSubscriptionSchema = z.object({
  subscriptionId: z.string().trim().min(1, 'Subscription ID is required'),
});
