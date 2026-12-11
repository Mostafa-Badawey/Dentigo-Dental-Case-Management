-- Run on your existing database only if you do NOT want to restart the app
-- (Program.cs applies the same upgrade automatically on startup).
-- Alternative: drop the database and let EnsureCreated recreate it.

-- 1) A phone caller is a "guest": no Patient row until check-in
DROP INDEX IX_Appointments_PatientId ON Appointments;      -- skip this line if the index does not exist
ALTER TABLE Appointments ALTER COLUMN PatientId INT NULL;
CREATE INDEX IX_Appointments_PatientId ON Appointments(PatientId);
ALTER TABLE Appointments ADD GuestName NVARCHAR(100) NULL, GuestPhone NVARCHAR(20) NULL, CheckedInAt DATETIME2 NULL;
GO

-- 2) Every appointment has a patient or a named guest
ALTER TABLE Appointments ADD CONSTRAINT CK_Appointments_PatientOrGuest
    CHECK (PatientId IS NOT NULL OR GuestName IS NOT NULL);

-- 3) One live appointment per doctor per slot (Status 3 = Cancelled frees the slot).
--    Fails if old data already has duplicates: fix them first.
CREATE UNIQUE INDEX UX_Appointments_Doctor_Slot
    ON Appointments(DoctorId, AppointmentDate, AppointmentTime) WHERE Status <> 3;

