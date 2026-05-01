-- CreateTable
CREATE TABLE "UserPreference" (
    "id" SERIAL NOT NULL,
    "userId" INTEGER NOT NULL,
    "city" TEXT,
    "locality" TEXT,
    "search" TEXT,
    "pgFor" TEXT,
    "sharingTypes" JSONB,
    "preferredTenant" TEXT,
    "availability" TEXT,
    "parking" TEXT,
    "foodIncluded" BOOLEAN,
    "rentMin" DOUBLE PRECISION,
    "rentMax" DOUBLE PRECISION,
    "amenities" JSONB,
    "nearby" JSONB,
    "restrictions" JSONB,
    "premiumSort" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "UserPreference_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "UserPreference_userId_key" ON "UserPreference"("userId");

-- AddForeignKey
ALTER TABLE "UserPreference" ADD CONSTRAINT "UserPreference_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
