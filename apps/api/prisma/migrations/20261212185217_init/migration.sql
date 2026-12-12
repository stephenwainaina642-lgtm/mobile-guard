-- CreateEnum
CREATE TYPE "Role" AS ENUM ('OWNER', 'SECURITY_ADMIN', 'IT_ADMIN', 'SUPPORT', 'AUDITOR', 'EMPLOYEE');

-- CreateEnum
CREATE TYPE "Platform" AS ENUM ('ANDROID', 'IOS');

-- CreateEnum
CREATE TYPE "DeviceState" AS ENUM ('PURCHASED', 'REGISTERED', 'ENROLLMENT_PENDING', 'ENROLLED', 'COMPLIANT', 'UNREACHABLE', 'NON_COMPLIANT', 'RECOVERY_PENDING', 'MANAGEMENT_LOST', 'RECOVERED', 'SUSPENDED', 'DECOMMISSIONED');

-- CreateTable
CREATE TABLE "Organisation" (
    "id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Organisation_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "User" (
    "id" UUID NOT NULL,
    "email" TEXT NOT NULL,
    "passwordHash" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "User_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "OrganisationMember" (
    "organisationId" UUID NOT NULL,
    "userId" UUID NOT NULL,
    "role" "Role" NOT NULL,

    CONSTRAINT "OrganisationMember_pkey" PRIMARY KEY ("organisationId","userId")
);

-- CreateTable
CREATE TABLE "Employee" (
    "id" UUID NOT NULL,
    "organisationId" UUID NOT NULL,
    "fullName" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "deactivatedAt" TIMESTAMP(3),

    CONSTRAINT "Employee_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Device" (
    "id" UUID NOT NULL,
    "organisationId" UUID NOT NULL,
    "assetTag" TEXT NOT NULL,
    "platform" "Platform" NOT NULL,
    "state" "DeviceState" NOT NULL DEFAULT 'REGISTERED',
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Device_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "DeviceAssignment" (
    "id" UUID NOT NULL,
    "organisationId" UUID NOT NULL,
    "deviceId" UUID NOT NULL,
    "employeeId" UUID NOT NULL,
    "assignedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "returnedAt" TIMESTAMP(3),

    CONSTRAINT "DeviceAssignment_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "AuditLog" (
    "id" UUID NOT NULL,
    "organisationId" UUID NOT NULL,
    "actorUserId" UUID NOT NULL,
    "action" TEXT NOT NULL,
    "targetId" UUID,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "AuditLog_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "User_email_key" ON "User"("email");

-- CreateIndex
CREATE UNIQUE INDEX "Employee_organisationId_id_key" ON "Employee"("organisationId", "id");

-- CreateIndex
CREATE UNIQUE INDEX "Employee_organisationId_email_key" ON "Employee"("organisationId", "email");

-- CreateIndex
CREATE UNIQUE INDEX "Device_organisationId_id_key" ON "Device"("organisationId", "id");

-- CreateIndex
CREATE UNIQUE INDEX "Device_organisationId_assetTag_key" ON "Device"("organisationId", "assetTag");

-- CreateIndex
CREATE INDEX "DeviceAssignment_organisationId_deviceId_idx" ON "DeviceAssignment"("organisationId", "deviceId");

-- CreateIndex
CREATE INDEX "AuditLog_organisationId_createdAt_idx" ON "AuditLog"("organisationId", "createdAt");
-- Append to the first migration. Create role mobileguard_app (no BYPASSRLS) beforehand.
GRANT USAGE ON SCHEMA public TO mobileguard_app;
GRANT SELECT, INSERT, UPDATE ON "Organisation","User","OrganisationMember","Employee","Device","DeviceAssignment" TO mobileguard_app;
GRANT SELECT, INSERT ON "AuditLog" TO mobileguard_app; -- append-only

ALTER TABLE "Organisation" ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant ON "Organisation"
  USING (id = NULLIF(current_setting('app.org_id', true), '')::uuid);

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['OrganisationMember','Employee','Device','DeviceAssignment','AuditLog'] LOOP
    EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY tenant ON %I USING ("organisationId" = NULLIF(current_setting(''app.org_id'', true), '''')::uuid)', t);
  END LOOP;
END $$;

-- Block cross-tenant references (foreign key checks ignore RLS)
ALTER TABLE "DeviceAssignment"
  ADD FOREIGN KEY ("organisationId","deviceId") REFERENCES "Device"("organisationId",id),
  ADD FOREIGN KEY ("organisationId","employeeId") REFERENCES "Employee"("organisationId",id);
CREATE UNIQUE INDEX one_open_assignment ON "DeviceAssignment"("deviceId") WHERE "returnedAt" IS NULL;

