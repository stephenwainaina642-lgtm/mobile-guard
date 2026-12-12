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
