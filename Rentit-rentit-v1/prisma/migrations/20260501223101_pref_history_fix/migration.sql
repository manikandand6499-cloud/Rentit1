-- DropIndex
DROP INDEX "UserPreference_userId_key";

-- CreateIndex
CREATE INDEX "UserPreference_userId_idx" ON "UserPreference"("userId");
