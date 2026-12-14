import { enqueueEmail } from './email.queue.js';
import { isSmtpConfigured } from './email.transport.js';
import type { EmailJob, EmailLang, EmailUser } from './email.types.js';
import { User } from '../users/user.model.js';
import { renderTemplate } from './templateEngine.js';

function langSuffix(lang: EmailLang): string {
  return lang;
}

type EmailUserRow = {
  email: string;
  firstName: string;
  isDeleted?: boolean;
  preferences?: {
    language?: EmailLang;
    notifications?: { email?: boolean };
  };
};

export async function loadEmailUserById(userId: string): Promise<EmailUser | null> {
  const userRaw = await User.findById(userId)
    .select('email firstName preferences isDeleted')
    .lean();
  if (!userRaw || Array.isArray(userRaw)) return null;
  const user = userRaw as unknown as EmailUserRow;
  if (user.preferences?.notifications?.email === false) return null;
  return {
    email: user.email,
    firstName: user.firstName,
    preferences: { language: user.preferences?.language ?? 'ar' },
  };
}

function buildJob(
  user: EmailUser,
  templateBase: string,
  subjectAr: string,
  subjectEn: string,
  vars: Record<string, string | number | undefined>,
): EmailJob {
  const lang = user.preferences.language;
  const filename = `${templateBase}.${langSuffix(lang)}.html`;
  const html = renderTemplate(filename, vars);
  const subject = lang === 'ar' ? subjectAr : subjectEn;
  return {
    to: user.email,
    subject,
    html,
    template: templateBase,
    lang,
  };
}

export async function sendVerificationEmail(
  user: EmailUser,
  otp: string,
): Promise<void> {
  if (isSmtpConfigured()) {
    const job = buildJob(
      user,
      'verification-code',
      'كود التحقق - مضمار',
      'Verification Code - Mudmar',
      { userName: user.firstName, otp },
    );
    await enqueueEmail(job);
  } else {
    console.log('\n\n================================');
    console.log(`🚀 [DEV OTP] Verification code for ${user.email} is: ${otp}`);
    console.log('================================\n\n');
  }
}

export async function sendWelcomeEmail(user: EmailUser): Promise<void> {
  if (isSmtpConfigured()) {
    const job = buildJob(
      user,
      'welcome',
      'مرحباً بك في مضمار',
      'Welcome to Mudmar',
      { userName: user.firstName },
    );
    await enqueueEmail(job);
  } else {
    console.log(`\n🚀 [DEV EMAIL] Welcome email for ${user.email} suppressed.\n`);
  }
}

export async function sendPasswordResetEmail(
  user: EmailUser,
  otp: string,
): Promise<void> {
  if (isSmtpConfigured()) {
    const job = buildJob(
      user,
      'password-reset',
      'إعادة تعيين كلمة المرور - مضمار',
      'Password Reset - Mudmar',
      { userName: user.firstName, otp },
    );
    await enqueueEmail(job);
  } else {
    console.log('\n\n================================');
    console.log(`🚀 [DEV OTP] Password reset code for ${user.email} is: ${otp}`);
    console.log('================================\n\n');
  }
}

export async function sendPasswordChangedEmail(
  user: EmailUser,
  changedAt: string,
): Promise<void> {
  const job = buildJob(
    user,
    'password-changed',
    'تم تغيير كلمة المرور - مضمار',
    'Password changed - Mudmar',
    { userName: user.firstName, changedAt },
  );
  await enqueueEmail(job);
}

export async function sendListingApprovedEmail(
  user: EmailUser,
  listingName: string,
): Promise<void> {
  const job = buildJob(
    user,
    'listing-approved',
    'تم اعتماد منشأتك - مضمار',
    'Your listing was approved - Mudmar',
    { userName: user.firstName, listingName },
  );
  await enqueueEmail(job);
}

export async function sendListingRejectedEmail(
  user: EmailUser,
  listingName: string,
  reason: string,
): Promise<void> {
  const job = buildJob(
    user,
    'listing-rejected',
    'تم رفض منشأتك - مضمار',
    'Your listing was rejected - Mudmar',
    { userName: user.firstName, listingName, reason },
  );
  await enqueueEmail(job);
}

export async function sendNewReviewEmail(
  user: EmailUser,
  listingName: string,
  rating: number,
  reviewerName: string,
): Promise<void> {
  const job = buildJob(
    user,
    'new-review',
    'تقييم جديد على منشأتك - مضمار',
    'New review on your listing - Mudmar',
    { userName: user.firstName, listingName, rating, reviewerName },
  );
  await enqueueEmail(job);
}

export async function sendSubscriptionConfirmedEmail(
  user: EmailUser,
  amount: string,
  currency: string,
  accessCode?: string,
  venueName?: string,
): Promise<void> {
  const job = buildJob(
    user,
    'subscription-confirmed',
    'تم تأكيد الدفع - مضمار',
    'Payment confirmed - Mudmar',
    { userName: user.firstName, amount, currency, accessCode, venueName },
  );
  await enqueueEmail(job);
}
