UPDATE "Business"
SET "trialEndsAt" = "createdAt" + INTERVAL '7 days'
WHERE "subscriptionStatus" = 'TRIAL'
  AND "subscriptionEndsAt" IS NULL
  AND (
    "trialEndsAt" IS NULL
    OR "trialEndsAt" = "createdAt" + INTERVAL '14 days'
  );
