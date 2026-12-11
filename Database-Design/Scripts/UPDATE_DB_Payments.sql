-- Run on your existing database only if you do NOT want to restart the app
-- (Program.cs applies the same upgrade automatically on startup).
-- Alternative: drop the database and let EnsureCreated recreate it.

-- 1) Payments: columns the entity already maps + soft delete (cancel) + visit link
ALTER TABLE Payments ADD DentalCaseId INT NULL;                 -- skip lines for columns that already exist
ALTER TABLE Payments ADD Notes NVARCHAR(500) NULL;
ALTER TABLE Payments ADD AppointmentId INT NULL;                -- payment for a visit without a treatment plan
ALTER TABLE Payments ADD IsCancelled BIT NOT NULL CONSTRAINT DF_Payments_IsCancelled DEFAULT 0;
ALTER TABLE Payments ADD CancelledAt DATETIME2 NULL;
ALTER TABLE Payments ADD CancelledByUserId INT NULL;
ALTER TABLE Payments ADD CancelReason NVARCHAR(500) NULL;
ALTER TABLE Payments ALTER COLUMN TreatmentPlanId INT NULL;     -- a visit payment has no plan
GO

-- 2) Visit fee: set by the doctor for a patient with no treatment plan
ALTER TABLE Appointments ADD VisitFee DECIMAL(18,2) NULL;
GO

-- 3) Audit log: every payment created / edited / cancelled
CREATE TABLE PaymentAuditLogs (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    PaymentId INT NOT NULL,
    Action NVARCHAR(20) NOT NULL,
    OldAmount DECIMAL(18,2) NULL,
    NewAmount DECIMAL(18,2) NULL,
    OldPaymentDate DATETIME2 NULL,
    NewPaymentDate DATETIME2 NULL,
    OldNotes NVARCHAR(500) NULL,
    NewNotes NVARCHAR(500) NULL,
    Reason NVARCHAR(500) NULL,
    ChangedByUserId INT NOT NULL,
    ChangedAt DATETIME2 NOT NULL,
    CONSTRAINT FK_PaymentAuditLogs_Payments FOREIGN KEY (PaymentId) REFERENCES Payments(Id),
    CONSTRAINT FK_PaymentAuditLogs_Users FOREIGN KEY (ChangedByUserId) REFERENCES Users(Id)
);
CREATE INDEX IX_PaymentAuditLogs_PaymentId ON PaymentAuditLogs(PaymentId);
GO

-- 4) Card payments (Stripe Checkout) - the app also does this automatically on start-up
ALTER TABLE Payments ADD StripeSessionId NVARCHAR(255) NULL;
ALTER TABLE Payments ADD StripePaymentIntentId NVARCHAR(255) NULL;
CREATE INDEX IX_Payments_StripeSessionId ON Payments(StripeSessionId);
GO

CREATE TABLE OnlineCheckouts (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    StripeSessionId NVARCHAR(255) NULL,
    PatientId INT NOT NULL,
    PayPlan BIT NOT NULL,
    TreatmentPlanId INT NULL,
    PlanAmount DECIMAL(18,2) NOT NULL,
    PayOutside BIT NOT NULL,
    AppointmentId INT NULL,
    ServiceName NVARCHAR(150) NULL,
    OutsideAmount DECIMAL(18,2) NOT NULL,
    PaymentDate DATETIME2 NOT NULL,
    Notes NVARCHAR(500) NULL,
    TotalAmount DECIMAL(18,2) NOT NULL,
    Currency NVARCHAR(10) NOT NULL,
    Status NVARCHAR(20) NOT NULL,
    FailureReason NVARCHAR(500) NULL,
    CreatedByUserId INT NOT NULL,
    CreatedAt DATETIME2 NOT NULL,
    CompletedAt DATETIME2 NULL
);
CREATE UNIQUE INDEX IX_OnlineCheckouts_StripeSessionId ON OnlineCheckouts(StripeSessionId) WHERE StripeSessionId IS NOT NULL;

GO

-- 5) InstaPay / wallet transfers (transfer reference of a payment) - the app also does this automatically on start-up
ALTER TABLE Payments ADD TransferReference NVARCHAR(50) NULL;
CREATE INDEX IX_Payments_TransferReference ON Payments(TransferReference);
GO

