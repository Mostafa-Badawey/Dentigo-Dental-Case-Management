-- Run on DentigoDb_Shahd (only if you keep the existing database).
-- Alternative: drop the database and let EnsureCreated recreate it.
CREATE TABLE DesignRequests (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    DentalCaseId INT NOT NULL,
    RequestedByUserId INT NOT NULL,
    AssignedLabUserId INT NOT NULL,
    Instructions NVARCHAR(1000) NOT NULL,
    Status INT NOT NULL,
    CreatedAt DATETIME2 NOT NULL,
    UpdatedAt DATETIME2 NULL,
    CONSTRAINT FK_DesignRequests_DentalCases FOREIGN KEY (DentalCaseId) REFERENCES DentalCases(Id),
    CONSTRAINT FK_DesignRequests_Users_Req FOREIGN KEY (RequestedByUserId) REFERENCES Users(Id),
    CONSTRAINT FK_DesignRequests_Users_Lab FOREIGN KEY (AssignedLabUserId) REFERENCES Users(Id)
);
CREATE INDEX IX_DesignRequests_DentalCaseId ON DesignRequests(DentalCaseId);
CREATE INDEX IX_DesignRequests_RequestedByUserId ON DesignRequests(RequestedByUserId);
CREATE INDEX IX_DesignRequests_AssignedLabUserId ON DesignRequests(AssignedLabUserId);

ALTER TABLE DesignVersions ADD DesignRequestId INT NULL, LabNotes NVARCHAR(MAX) NULL;
ALTER TABLE DesignVersions ADD CONSTRAINT FK_DesignVersions_DesignRequests
    FOREIGN KEY (DesignRequestId) REFERENCES DesignRequests(Id);
CREATE INDEX IX_DesignVersions_DesignRequestId ON DesignVersions(DesignRequestId);

