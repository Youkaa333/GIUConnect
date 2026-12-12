/* ============================================================================
   GIU Germany Connect - Milestone 3 database changes
   ----------------------------------------------------------------------------
   Run AFTER 01_GIUConnect_MS2.sql (GIUConnect_Full.sql already contains both).

   The Milestone 3 rules allow new procedures only for registration, login and
   logout. This file therefore adds ONLY:
     1. password columns (salted SHA2_256 hash) + a profile picture column on Person
     2. RegisterSystemAdmin  - self-registration of a system admin (requirement a)
     3. SetAccountPassword   - gives a login password to a user an admin created
                               with AddStudent / AddGIUAcademic / AddPartnerProfessor /
                               AddCompanyRep (requirement b: "which creates their accounts")
     4. UserLogin            - login; refuses deactivated / suspended accounts (requirement c)
     5. SetProfilePicture    - stores the path of an uploaded profile picture (bonus)
     6. demo passwords for the sample users
   Logout is handled by the website (the authentication cookie is deleted).

   Why SetAccountPassword instead of adding a @password parameter to the Add*
   procedures?  The Add* signatures are fixed by the Milestone 2 user stories,
   so we keep them unchanged. The website calls the Add* procedure first and
   then SetAccountPassword with the id it returned and the password the admin typed.

   Fixes to Milestone 2 procedures/functions: none were needed so far. Any later
   fix is added at the end of this file with CREATE OR ALTER and a comment.
   ============================================================================ */
USE GIUConnect;
GO

-------------------------------------------------------------------------------
-- 1. New columns
-------------------------------------------------------------------------------
IF COL_LENGTH('dbo.Person', 'password_hash') IS NULL
    ALTER TABLE Person ADD password_hash VARBINARY(32) NULL,   -- SHA2_256(salt + password)
                           password_salt VARBINARY(16) NULL;   -- random salt, one per person
GO
IF COL_LENGTH('dbo.Person', 'profile_picture') IS NULL
    ALTER TABLE Person ADD profile_picture VARCHAR(300) NULL;  -- e.g. /uploads/profile-pictures/3.jpg
GO

-------------------------------------------------------------------------------
-- 2. Set (or reset) the password of an existing person
-------------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.SetAccountPassword
    @person_id INT,
    @password  VARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @salt VARBINARY(16) = CRYPT_GEN_RANDOM(16);

    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @person_id)
        THROW 50003, 'Person not found.', 1;
    IF @password IS NULL OR LEN(@password) < 8
        THROW 50001, 'The password must have at least 8 characters.', 1;

    UPDATE Person
    SET password_salt = @salt,
        password_hash = HASHBYTES('SHA2_256', @salt + CAST(@password AS VARBINARY(128)))
    WHERE person_id = @person_id;

    SELECT 'Password set. The user can now log in.' AS Message, @person_id AS NewId;
END;
GO

-------------------------------------------------------------------------------
-- 3. System admin self-registration: Person + SystemAdmin + password
-------------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.RegisterSystemAdmin
    @full_name VARCHAR(150),
    @email     VARCHAR(150),
    @phone     VARCHAR(30),
    @password  VARCHAR(128),
    @person_id INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @salt VARBINARY(16) = CRYPT_GEN_RANDOM(16);

    IF NULLIF(LTRIM(RTRIM(@full_name)), '') IS NULL
        THROW 50001, 'Full name is required.', 1;
    IF @email IS NULL OR @email NOT LIKE '%_@_%._%'
        THROW 50001, 'The email address is not valid. Enter an address such as name@example.com.', 1;
    IF EXISTS (SELECT 1 FROM Person WHERE email = @email)
        THROW 50002, 'An account with this email already exists. Log in instead, or use another email.', 1;
    IF @password IS NULL OR LEN(@password) < 8
        THROW 50001, 'The password must have at least 8 characters.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Person (full_name, email, phone, password_salt, password_hash)
        VALUES (@full_name, @email, @phone, @salt, HASHBYTES('SHA2_256', @salt + CAST(@password AS VARBINARY(128))));
        SET @person_id = SCOPE_IDENTITY();
        INSERT INTO SystemAdmin (person_id) VALUES (@person_id);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('Admin account created for ', @full_name, ' (ID ', @person_id, '). You can now log in.') AS Message,
           @person_id AS NewId;
END;
GO

-------------------------------------------------------------------------------
-- 4. Login: checks the password and the account status, returns the user's roles
-------------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.UserLogin
    @email    VARCHAR(150),
    @password VARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id INT, @hash VARBINARY(32), @salt VARBINARY(16), @status VARCHAR(20), @msg NVARCHAR(300);

    SELECT @id = person_id, @hash = password_hash, @salt = password_salt, @status = account_status
    FROM Person WHERE email = @email;

    -- same message for "unknown email" and "wrong password" so that emails cannot be guessed
    IF @id IS NULL OR @hash IS NULL
       OR HASHBYTES('SHA2_256', @salt + CAST(@password AS VARBINARY(128))) <> @hash
        THROW 50010, 'Incorrect email or password. Check your details and try again.', 1;

    IF @status <> 'Active'
    BEGIN
        SET @msg = CONCAT('Your account is ', @status, '. Please contact a system admin to reactivate it.');
        THROW 50011, @msg, 1;
    END;

    SELECT p.person_id, p.full_name, p.email, p.account_status, p.profile_picture,
           (SELECT STRING_AGG(r.role_name, ',') FROM PersonRoleView r WHERE r.person_id = p.person_id) AS roles
    FROM Person p
    WHERE p.person_id = @id;
END;
GO

-------------------------------------------------------------------------------
-- 5. Bonus: save the path of the uploaded profile picture
-------------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.SetProfilePicture
    @person_id       INT,
    @profile_picture VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @person_id)
        THROW 50003, 'Person not found.', 1;

    UPDATE Person SET profile_picture = @profile_picture WHERE person_id = @person_id;
    SELECT 'Profile picture updated.' AS Message, @person_id AS NewId;
END;
GO

-------------------------------------------------------------------------------
-- 6. Demo passwords: every sample user gets the password  Giu@2026
--    (demo data only - listed in the README)
-------------------------------------------------------------------------------
SET NOCOUNT ON;
DECLARE @pid INT = (SELECT MIN(person_id) FROM Person WHERE password_hash IS NULL);
WHILE @pid IS NOT NULL
BEGIN
    EXEC dbo.SetAccountPassword @person_id = @pid, @password = 'Giu@2026';
    SET @pid = (SELECT MIN(person_id) FROM Person WHERE password_hash IS NULL AND person_id > @pid);
END;
GO

/* ----------------------------------------------------------------------------
   Tests
   EXEC dbo.UserLogin 'amira.salem@giu.example', 'Giu@2026';           -- admin
   EXEC dbo.UserLogin 'ahmed.fathy@giu.example', 'Giu@2026';           -- academic + coordinator + provider + interviewer
   EXEC dbo.UserLogin 'hady.nasser@student.giu.example', 'Giu@2026';   -- refused: suspended
   EXEC dbo.UserLogin 'amira.salem@giu.example', 'wrong';              -- refused: wrong password
   EXEC dbo.RegisterSystemAdmin 'New Admin', 'new.admin@giu.example', NULL, 'Secret123!';
   ---------------------------------------------------------------------------- */

/* ============================================================================
   Fixes to Milestone 2 objects (CREATE OR ALTER) - none so far
   ============================================================================ */
