/* ============================================================================
   GIU Germany Connect - Academic Opportunities and Cooperation Portal
   Milestone 2: tables, sample data, stored procedures and functions
   ----------------------------------------------------------------------------
   Target : SQL Server 2019 or later (uses STRING_AGG, CONCAT_WS, CREATE OR ALTER)
   Run    : open in SSMS and press F5 (Execute). The script drops and re-creates
            the GIUConnect database, so it can be run again at any time.
   Errors : every procedure validates its input and raises a clear message with
            THROW (error numbers 50001-50004) that the website shows to the user:
              50001 = invalid input      50002 = duplicate
              50003 = not found          50004 = business rule violated
   Output : procedures return a result set  (Message, NewId)  and, where the
            user story says "new @x_id", also an OUTPUT parameter with a default
            value so that callers may omit it.
   ============================================================================ */

USE master;
GO
IF DB_ID('GIUConnect') IS NOT NULL
BEGIN
    ALTER DATABASE GIUConnect SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE GIUConnect;
END
GO
CREATE DATABASE GIUConnect;
GO
USE GIUConnect;
GO

/* ============================================================================
   PART 1 - TABLES
   ============================================================================ */

-------------------------------------------------------------------------------
-- 1.1 Persons and their roles (ISA: every subtype shares the Person PK)
-------------------------------------------------------------------------------
CREATE TABLE Person (
    person_id      INT IDENTITY(1,1) PRIMARY KEY,
    full_name      VARCHAR(150) NOT NULL,
    email          VARCHAR(150) NOT NULL UNIQUE,
    phone          VARCHAR(30)  NULL,
    account_status VARCHAR(20)  NOT NULL DEFAULT 'Active'
                   CHECK (account_status IN ('Active', 'Deactivated', 'Suspended')),
    created_at     DATETIME     NOT NULL DEFAULT GETDATE()
);

CREATE TABLE SystemAdmin (
    person_id INT PRIMARY KEY REFERENCES Person(person_id)
);

-------------------------------------------------------------------------------
-- 1.2 GIU academic catalogue
-------------------------------------------------------------------------------
CREATE TABLE Faculty (
    faculty_id  INT IDENTITY(1,1) PRIMARY KEY,
    name        VARCHAR(150) NOT NULL UNIQUE,
    description VARCHAR(500) NULL
);

CREATE TABLE Department (
    dept_id     INT IDENTITY(1,1) PRIMARY KEY,
    name        VARCHAR(150) NOT NULL,
    description VARCHAR(500) NULL,
    faculty_id  INT NOT NULL REFERENCES Faculty(faculty_id),
    CONSTRAINT UQ_Department UNIQUE (name, faculty_id)
);

CREATE TABLE Program (
    program_id         INT IDENTITY(1,1) PRIMARY KEY,
    name               VARCHAR(150) NOT NULL,
    degree_level       VARCHAR(30)  NOT NULL CHECK (degree_level IN ('Bachelor', 'Master', 'PhD')),
    total_credit_hours INT          NOT NULL CHECK (total_credit_hours > 0),
    description        VARCHAR(500) NULL,
    dept_id            INT NOT NULL REFERENCES Department(dept_id),
    CONSTRAINT UQ_Program UNIQUE (name, dept_id)
);

CREATE TABLE Field (
    field_id    INT IDENTITY(1,1) PRIMARY KEY,
    name        VARCHAR(100) NOT NULL UNIQUE,
    description VARCHAR(500) NULL
);

-- a program can be classified under several academic fields
CREATE TABLE ProgramField (
    program_id INT NOT NULL REFERENCES Program(program_id),
    field_id   INT NOT NULL REFERENCES Field(field_id),
    PRIMARY KEY (program_id, field_id)
);

CREATE TABLE ResearchArea (
    area_id     INT IDENTITY(1,1) PRIMARY KEY,
    name        VARCHAR(150) NOT NULL UNIQUE,
    description VARCHAR(500) NULL,
    field_id    INT NOT NULL REFERENCES Field(field_id)
);

CREATE TABLE Course (
    course_id    INT IDENTITY(1,1) PRIMARY KEY,
    code         VARCHAR(20)  NOT NULL UNIQUE,
    title        VARCHAR(150) NOT NULL,
    credit_hours INT NOT NULL CHECK (credit_hours BETWEEN 1 AND 30),
    level        INT NOT NULL CHECK (level BETWEEN 1 AND 10),
    program_id   INT NOT NULL REFERENCES Program(program_id)
);

CREATE TABLE Prerequisite (
    course_id        INT NOT NULL REFERENCES Course(course_id),
    prereq_course_id INT NOT NULL REFERENCES Course(course_id),
    PRIMARY KEY (course_id, prereq_course_id),
    CHECK (course_id <> prereq_course_id)
);

CREATE TABLE Skill (
    skill_id    INT IDENTITY(1,1) PRIMARY KEY,
    name        VARCHAR(100) NOT NULL UNIQUE,
    category    VARCHAR(50)  NULL,
    description VARCHAR(500) NULL
);

-------------------------------------------------------------------------------
-- 1.3 Students
-------------------------------------------------------------------------------
CREATE TABLE Student (
    person_id        INT PRIMARY KEY REFERENCES Person(person_id),
    student_no       VARCHAR(20)  NOT NULL UNIQUE,
    current_semester INT          NOT NULL CHECK (current_semester BETWEEN 1 AND 14),
    gpa              DECIMAL(3,2) NULL CHECK (gpa BETWEEN 0.70 AND 5.00),   -- German grading scale (0.7 best, 5.0 fail)
    language_level   VARCHAR(30)  NULL CHECK (language_level IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2', 'Native')),
    cv               VARCHAR(300) NULL,
    program_id       INT NOT NULL REFERENCES Program(program_id)
);

CREATE TABLE StudentCompletedCourse (
    student_id INT NOT NULL REFERENCES Student(person_id),
    course_id  INT NOT NULL REFERENCES Course(course_id),
    PRIMARY KEY (student_id, course_id)
);

CREATE TABLE StudentSkill (
    student_id INT NOT NULL REFERENCES Student(person_id),
    skill_id   INT NOT NULL REFERENCES Skill(skill_id),
    PRIMARY KEY (student_id, skill_id)
);

CREATE TABLE StudentInterest (
    student_id INT          NOT NULL REFERENCES Student(person_id),
    interest   VARCHAR(100) NOT NULL,
    PRIMARY KEY (student_id, interest)
);

-------------------------------------------------------------------------------
-- 1.4 GIU academics and their coordinator roles
-------------------------------------------------------------------------------
CREATE TABLE GIUAcademic (
    person_id     INT PRIMARY KEY REFERENCES Person(person_id),
    academic_rank VARCHAR(50) NOT NULL,
    dept_id       INT NOT NULL REFERENCES Department(dept_id)
);

CREATE TABLE CooperationCoordinator (
    person_id INT PRIMARY KEY REFERENCES GIUAcademic(person_id)
);

CREATE TABLE ProgramCoordinator (
    person_id INT PRIMARY KEY REFERENCES GIUAcademic(person_id)
);

CREATE TABLE AcademicResearchInterest (
    academic_id INT NOT NULL REFERENCES GIUAcademic(person_id),
    area_id     INT NOT NULL REFERENCES ResearchArea(area_id),
    PRIMARY KEY (academic_id, area_id)
);

-------------------------------------------------------------------------------
-- 1.5 Partner universities and partner professors
-------------------------------------------------------------------------------
CREATE TABLE PartnerUniversity (
    uni_id             INT IDENTITY(1,1) PRIMARY KEY,
    name               VARCHAR(150) NOT NULL UNIQUE,
    country            VARCHAR(60)  NOT NULL,
    city               VARCHAR(60)  NULL,
    description        VARCHAR(500) NULL,
    partnership_status VARCHAR(30)  NOT NULL DEFAULT 'Prospective'
                       CHECK (partnership_status IN ('Prospective', 'Active', 'Suspended', 'Ended')),
    contact_info       VARCHAR(300) NULL
);

CREATE TABLE PartnerDepartment (
    pdept_id       INT IDENTITY(1,1) PRIMARY KEY,
    name           VARCHAR(150) NOT NULL,
    description    VARCHAR(500) NULL,
    partner_uni_id INT NOT NULL REFERENCES PartnerUniversity(uni_id),
    CONSTRAINT UQ_PartnerDepartment UNIQUE (name, partner_uni_id)
);

CREATE TABLE PartnerProgram (
    pprog_id     INT IDENTITY(1,1) PRIMARY KEY,
    name         VARCHAR(150) NOT NULL,
    degree_level VARCHAR(30)  NOT NULL CHECK (degree_level IN ('Bachelor', 'Master', 'PhD')),
    description  VARCHAR(500) NULL,
    pdept_id     INT NOT NULL REFERENCES PartnerDepartment(pdept_id),
    CONSTRAINT UQ_PartnerProgram UNIQUE (name, pdept_id)
);

CREATE TABLE PartnerProgramField (
    pprog_id INT NOT NULL REFERENCES PartnerProgram(pprog_id),
    field_id INT NOT NULL REFERENCES Field(field_id),
    PRIMARY KEY (pprog_id, field_id)
);

CREATE TABLE PartnerProfessor (
    person_id INT PRIMARY KEY REFERENCES Person(person_id),
    title     VARCHAR(50) NULL,
    pdept_id  INT NOT NULL REFERENCES PartnerDepartment(pdept_id)
);

CREATE TABLE PartnerResearchInterest (
    partner_prof_id INT NOT NULL REFERENCES PartnerProfessor(person_id),
    area_id         INT NOT NULL REFERENCES ResearchArea(area_id),
    PRIMARY KEY (partner_prof_id, area_id)
);

-------------------------------------------------------------------------------
-- 1.6 Company representatives, topic providers, interviewers
-------------------------------------------------------------------------------
CREATE TABLE CompanyRepresentative (
    person_id    INT PRIMARY KEY REFERENCES Person(person_id),
    company_name VARCHAR(150) NOT NULL,
    sector       VARCHAR(100) NULL,
    position     VARCHAR(100) NULL,
    location     VARCHAR(100) NULL
);

-- a GIU academic, partner professor or company representative allowed to submit thesis topics
CREATE TABLE TopicProvider (
    person_id     INT PRIMARY KEY REFERENCES Person(person_id),
    registered_at DATETIME NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Interviewer (
    interviewer_id INT IDENTITY(1,1) PRIMARY KEY,
    person_id      INT NOT NULL UNIQUE REFERENCES Person(person_id),
    role           VARCHAR(100) NOT NULL
);

-------------------------------------------------------------------------------
-- 1.7 Cooperation agreements (ISA: Mobility / Research / GeneralMoU)
-------------------------------------------------------------------------------
CREATE TABLE CooperationAgreement (
    agreement_id   INT IDENTITY(1,1) PRIMARY KEY,
    title          VARCHAR(200) NOT NULL,
    scope          VARCHAR(500) NULL,
    start_date     DATE NOT NULL,
    end_date       DATE NOT NULL,
    status         VARCHAR(30) NOT NULL DEFAULT 'Active'
                   CHECK (status IN ('Draft', 'Active', 'Suspended', 'Expired', 'Terminated')),
    agreement_type VARCHAR(20) NOT NULL CHECK (agreement_type IN ('Mobility', 'Research', 'GeneralMoU')),
    partner_uni_id INT NOT NULL REFERENCES PartnerUniversity(uni_id),
    coordinator_id INT NOT NULL REFERENCES CooperationCoordinator(person_id),
    CHECK (end_date > start_date)
);

CREATE TABLE MobilityAgreement (
    agreement_id        INT PRIMARY KEY REFERENCES CooperationAgreement(agreement_id),
    exchange_terms      VARCHAR(500) NULL,
    double_degree_terms VARCHAR(500) NULL,
    seat_quota          INT NOT NULL CHECK (seat_quota > 0),
    tuition_arrangement VARCHAR(300) NULL
);

CREATE TABLE ResearchAgreement (
    agreement_id      INT PRIMARY KEY REFERENCES CooperationAgreement(agreement_id),
    ip_terms          VARCHAR(500) NULL,
    funding_framework VARCHAR(300) NULL
);

CREATE TABLE GeneralMoU (
    agreement_id  INT PRIMARY KEY REFERENCES CooperationAgreement(agreement_id),
    intent        VARCHAR(500) NULL,
    collab_scope  VARCHAR(500) NULL,
    renewal_terms VARCHAR(300) NULL
);

-- multivalued attributes of the agreement subtypes
CREATE TABLE AgreementProgram (
    agreement_id INT NOT NULL REFERENCES MobilityAgreement(agreement_id),
    program_id   INT NOT NULL REFERENCES Program(program_id),
    PRIMARY KEY (agreement_id, program_id)
);

CREATE TABLE AgreementSemester (
    agreement_id INT NOT NULL REFERENCES MobilityAgreement(agreement_id),
    semester     VARCHAR(30) NOT NULL,
    PRIMARY KEY (agreement_id, semester)
);

CREATE TABLE AgreementResearchArea (
    agreement_id INT NOT NULL REFERENCES ResearchAgreement(agreement_id),
    area_id      INT NOT NULL REFERENCES ResearchArea(area_id),
    PRIMARY KEY (agreement_id, area_id)
);

-------------------------------------------------------------------------------
-- 1.8 Opportunities (ISA: ShortProgram / MobilityProgram / ThesisTopic / IndustryPlacement)
--     opp_type is NULL for a general opportunity that has not been given a subtype yet
--     (a company representative can later offer it as an industry placement).
-------------------------------------------------------------------------------
CREATE TABLE Opportunity (
    opp_id         INT IDENTITY(1,1) PRIMARY KEY,
    title          VARCHAR(200)  NOT NULL,
    description    VARCHAR(1000) NULL,
    app_open_date  DATE NOT NULL,
    app_close_date DATE NOT NULL,
    capacity       INT  NOT NULL CHECK (capacity > 0),
    location_mode  VARCHAR(30) NOT NULL CHECK (location_mode IN ('Onsite', 'Online', 'Hybrid')),
    status         VARCHAR(30) NOT NULL DEFAULT 'Open' CHECK (status IN ('Open', 'Closed', 'Cancelled')),
    opp_type       VARCHAR(30) NULL
                   CHECK (opp_type IN ('ShortProgram', 'MobilityProgram', 'ThesisTopic', 'IndustryPlacement')),
    agreement_id   INT NULL REFERENCES CooperationAgreement(agreement_id),
    created_at     DATETIME NOT NULL DEFAULT GETDATE(),
    CHECK (app_close_date >= app_open_date)
);

-- host_uni_id NULL means the short program is hosted by GIU itself
CREATE TABLE ShortProgram (
    opp_id               INT PRIMARY KEY REFERENCES Opportunity(opp_id),
    duration             VARCHAR(50)  NULL,
    location             VARCHAR(100) NULL,
    hosting_arrangements VARCHAR(300) NULL,
    host_uni_id          INT NULL REFERENCES PartnerUniversity(uni_id)
);

-- a NULL sending/host university means GIU (GIU is not a partner university)
CREATE TABLE MobilityProgram (
    opp_id         INT PRIMARY KEY REFERENCES Opportunity(opp_id),
    mobility_type  VARCHAR(50) NOT NULL CHECK (mobility_type IN ('Exchange', 'Double Degree')),
    duration       VARCHAR(50) NULL,
    sending_uni_id INT NULL REFERENCES PartnerUniversity(uni_id),
    host_uni_id    INT NULL REFERENCES PartnerUniversity(uni_id),
    CHECK (sending_uni_id IS NOT NULL OR host_uni_id IS NOT NULL)
);

CREATE TABLE ThesisTopic (
    opp_id             INT PRIMARY KEY REFERENCES Opportunity(opp_id),
    provider_id        INT NOT NULL REFERENCES TopicProvider(person_id),
    expected_outcomes  VARCHAR(500) NULL,
    funding_info       VARCHAR(300) NULL,
    travel_info        VARCHAR(300) NULL,
    accommodation_info VARCHAR(300) NULL,
    supervisor_id      INT NOT NULL REFERENCES GIUAcademic(person_id),
    co_supervisor_id   INT NULL     REFERENCES PartnerProfessor(person_id)
);

CREATE TABLE IndustryPlacement (
    opp_id            INT PRIMARY KEY REFERENCES Opportunity(opp_id),
    offered_by_rep_id INT NOT NULL REFERENCES CompanyRepresentative(person_id)
);

-- requirements and other multivalued attributes of an opportunity
CREATE TABLE OpportunityField (
    opp_id   INT NOT NULL REFERENCES Opportunity(opp_id),
    field_id INT NOT NULL REFERENCES Field(field_id),
    PRIMARY KEY (opp_id, field_id)
);

CREATE TABLE OpportunityEligibleProgram (
    opp_id     INT NOT NULL REFERENCES Opportunity(opp_id),
    program_id INT NOT NULL REFERENCES Program(program_id),
    PRIMARY KEY (opp_id, program_id)
);

CREATE TABLE OpportunityPrerequisite (
    opp_id    INT NOT NULL REFERENCES Opportunity(opp_id),
    course_id INT NOT NULL REFERENCES Course(course_id),
    PRIMARY KEY (opp_id, course_id)
);

CREATE TABLE OpportunityRequiredSkill (
    opp_id   INT NOT NULL REFERENCES Opportunity(opp_id),
    skill_id INT NOT NULL REFERENCES Skill(skill_id),
    PRIMARY KEY (opp_id, skill_id)
);

CREATE TABLE OpportunityLanguageRequirement (
    opp_id       INT NOT NULL REFERENCES Opportunity(opp_id),
    language_req VARCHAR(50) NOT NULL,
    PRIMARY KEY (opp_id, language_req)
);

CREATE TABLE OpportunityRelevantDate (
    opp_id        INT  NOT NULL REFERENCES Opportunity(opp_id),
    relevant_date DATE NOT NULL,
    PRIMARY KEY (opp_id, relevant_date)
);

CREATE TABLE ThesisArea (
    opp_id  INT NOT NULL REFERENCES ThesisTopic(opp_id),
    area_id INT NOT NULL REFERENCES ResearchArea(area_id),
    PRIMARY KEY (opp_id, area_id)
);

-------------------------------------------------------------------------------
-- 1.9 Applications, documents, interviews
-------------------------------------------------------------------------------
CREATE TABLE Application (
    app_id        INT IDENTITY(1,1) PRIMARY KEY,
    student_id    INT NOT NULL REFERENCES Student(person_id),
    opp_id        INT NOT NULL REFERENCES Opportunity(opp_id),
    info          VARCHAR(500) NULL,
    app_date      DATETIME NOT NULL DEFAULT GETDATE(),
    status        VARCHAR(20) NOT NULL DEFAULT 'Pending'
                  CHECK (status IN ('Pending', 'Accepted', 'Rejected', 'Withdrawn')),
    decision_date DATETIME NULL,
    CONSTRAINT UQ_Application UNIQUE (student_id, opp_id)      -- a student applies only once
);

CREATE TABLE ApplicationDocument (
    doc_id      INT IDENTITY(1,1) PRIMARY KEY,
    app_id      INT NOT NULL REFERENCES Application(app_id),
    doc_type    VARCHAR(50)  NOT NULL,
    file_ref    VARCHAR(300) NOT NULL,
    uploaded_at DATETIME NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Interview (
    interview_id   INT IDENTITY(1,1) PRIMARY KEY,
    app_id         INT  NOT NULL REFERENCES Application(app_id),
    interview_date DATE NOT NULL,
    interview_time TIME NOT NULL,
    location_mode  VARCHAR(30) NOT NULL CHECK (location_mode IN ('Onsite', 'Online', 'Hybrid')),
    outcome        VARCHAR(50)  NULL CHECK (outcome IN ('Passed', 'Failed', 'No Show', 'On Hold')),
    notes          VARCHAR(500) NULL
);

CREATE TABLE InterviewAssignment (
    interview_id   INT NOT NULL REFERENCES Interview(interview_id),
    interviewer_id INT NOT NULL REFERENCES Interviewer(interviewer_id),
    PRIMARY KEY (interview_id, interviewer_id)
);

-------------------------------------------------------------------------------
-- 1.10 Participations (ISA: StudentMobility / ProgramParticipation)
-------------------------------------------------------------------------------
CREATE TABLE Participation (
    part_id    INT IDENTITY(1,1) PRIMARY KEY,
    app_id     INT NOT NULL UNIQUE REFERENCES Application(app_id),
    part_type  VARCHAR(20) NOT NULL CHECK (part_type IN ('Mobility', 'Program')),
    start_date DATE NOT NULL,
    end_date   DATE NOT NULL,
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    CHECK (end_date >= start_date)
);

CREATE TABLE StudentMobility (
    part_id           INT PRIMARY KEY REFERENCES Participation(part_id),
    pre_travel_status VARCHAR(50)  NOT NULL DEFAULT 'Not Started',
    during_status     VARCHAR(50)  NOT NULL DEFAULT 'Not Started',
    post_status       VARCHAR(50)  NOT NULL DEFAULT 'Not Started',
    final_outcome     VARCHAR(300) NULL
);

CREATE TABLE ProgramParticipation (
    part_id        INT PRIMARY KEY REFERENCES Participation(part_id),
    payment_status VARCHAR(30) NOT NULL DEFAULT 'Pending',
    visa_status    VARCHAR(30) NOT NULL DEFAULT 'Not Started',
    travel_status  VARCHAR(30) NOT NULL DEFAULT 'Not Booked'
);

CREATE TABLE CourseEquivalency (
    part_id             INT          NOT NULL REFERENCES StudentMobility(part_id),
    host_course_title   VARCHAR(150) NOT NULL,
    host_credits        DECIMAL(4,1) NOT NULL CHECK (host_credits > 0),
    transferred_credits DECIMAL(4,1) NOT NULL CHECK (transferred_credits >= 0),
    giu_course_id       INT NOT NULL REFERENCES Course(course_id),
    approval_status     VARCHAR(30) NOT NULL DEFAULT 'Pending'
                        CHECK (approval_status IN ('Pending', 'Approved', 'Rejected')),
    PRIMARY KEY (part_id, host_course_title)
);

-------------------------------------------------------------------------------
-- 1.11 Funding
-------------------------------------------------------------------------------
CREATE TABLE FundingOpportunity (
    fund_id     INT IDENTITY(1,1) PRIMARY KEY,
    title       VARCHAR(200) NOT NULL,
    type        VARCHAR(30)  NOT NULL CHECK (type IN ('Scholarship', 'Grant', 'TravelGrant', 'ResearchGrant')),
    provider    VARCHAR(150) NULL,
    amount      DECIMAL(12,2) NULL CHECK (amount >= 0),
    deadline    DATE NOT NULL,
    status      VARCHAR(20) NOT NULL DEFAULT 'Open' CHECK (status IN ('Open', 'Closed')),
    description VARCHAR(500) NULL
);

CREATE TABLE MobilityFunding (
    fund_id INT NOT NULL REFERENCES FundingOpportunity(fund_id),
    part_id INT NOT NULL REFERENCES StudentMobility(part_id),
    PRIMARY KEY (fund_id, part_id)
);

-------------------------------------------------------------------------------
-- 1.12 Professor visits
-------------------------------------------------------------------------------
CREATE TABLE ProfessorVisit (
    visit_id          INT IDENTITY(1,1) PRIMARY KEY,
    partner_prof_id   INT NOT NULL REFERENCES PartnerProfessor(person_id),
    host_faculty_id   INT NOT NULL REFERENCES Faculty(faculty_id),
    coordinator_id    INT NOT NULL REFERENCES CooperationCoordinator(person_id),
    agreement_id      INT NOT NULL REFERENCES CooperationAgreement(agreement_id),
    start_date        DATE NOT NULL,
    end_date          DATE NOT NULL,
    purpose           VARCHAR(300) NULL,
    travel_arr        VARCHAR(300) NULL,
    accommodation_arr VARCHAR(300) NULL,
    status            VARCHAR(30) NOT NULL DEFAULT 'Requested'
                      CHECK (status IN ('Requested', 'Scheduled', 'Confirmed', 'Completed', 'Cancelled')),
    follow_up_report  VARCHAR(1000) NULL,
    CHECK (end_date >= start_date)
);

CREATE TABLE AgendaItem (
    visit_id      INT NOT NULL REFERENCES ProfessorVisit(visit_id),
    seq_no        INT NOT NULL,
    activity_type VARCHAR(30) NOT NULL
                  CHECK (activity_type IN ('Lecture', 'Seminar', 'Workshop', 'Meeting', 'Lab Visit', 'Social', 'Other')),
    title         VARCHAR(200) NOT NULL,
    date_time     DATETIME NOT NULL,
    location      VARCHAR(100) NULL,
    audience      VARCHAR(100) NULL,
    PRIMARY KEY (visit_id, seq_no)
);

CREATE TABLE VisitOutcome (
    visit_id INT NOT NULL REFERENCES ProfessorVisit(visit_id),
    outcome  VARCHAR(200) NOT NULL,
    PRIMARY KEY (visit_id, outcome)
);

-------------------------------------------------------------------------------
-- 1.13 Research projects
-------------------------------------------------------------------------------
CREATE TABLE ResearchProject (
    project_id       INT IDENTITY(1,1) PRIMARY KEY,
    title            VARCHAR(200)  NOT NULL,
    description      VARCHAR(1000) NULL,
    start_date       DATE NOT NULL,
    end_date         DATE NOT NULL,
    status           VARCHAR(30) NOT NULL DEFAULT 'Planned'
                     CHECK (status IN ('Planned', 'Active', 'Completed', 'Cancelled')),
    res_agreement_id INT NULL REFERENCES ResearchAgreement(agreement_id),
    pi_id            INT NOT NULL REFERENCES GIUAcademic(person_id),   -- principal investigator
    CHECK (end_date > start_date)
);

CREATE TABLE ProjectArea (
    project_id INT NOT NULL REFERENCES ResearchProject(project_id),
    area_id    INT NOT NULL REFERENCES ResearchArea(area_id),
    PRIMARY KEY (project_id, area_id)
);

CREATE TABLE ProjectGIUParticipant (
    project_id  INT NOT NULL REFERENCES ResearchProject(project_id),
    academic_id INT NOT NULL REFERENCES GIUAcademic(person_id),
    role        VARCHAR(50) NOT NULL,
    PRIMARY KEY (project_id, academic_id)
);

CREATE TABLE ProjectPartnerParticipant (
    project_id      INT NOT NULL REFERENCES ResearchProject(project_id),
    partner_prof_id INT NOT NULL REFERENCES PartnerProfessor(person_id),
    role            VARCHAR(50) NOT NULL,
    PRIMARY KEY (project_id, partner_prof_id)
);

CREATE TABLE ProjectDeadline (
    project_id INT  NOT NULL REFERENCES ResearchProject(project_id),
    deadline   DATE NOT NULL,
    PRIMARY KEY (project_id, deadline)
);

CREATE TABLE ResearchOutput (
    output_id   INT IDENTITY(1,1) PRIMARY KEY,
    project_id  INT NOT NULL REFERENCES ResearchProject(project_id),
    type        VARCHAR(30) NOT NULL CHECK (type IN ('Publication', 'Deliverable', 'Dataset', 'Report')),
    title       VARCHAR(200) NOT NULL,
    output_date DATE NOT NULL,
    reference   VARCHAR(200) NULL,
    status      VARCHAR(30) NOT NULL DEFAULT 'Planned'
                CHECK (status IN ('Planned', 'In Progress', 'Submitted', 'Accepted', 'Published'))
);

CREATE TABLE ProjectFunding (
    project_id INT NOT NULL REFERENCES ResearchProject(project_id),
    fund_id    INT NOT NULL REFERENCES FundingOpportunity(fund_id),
    PRIMARY KEY (project_id, fund_id)
);

-------------------------------------------------------------------------------
-- 1.14 Notifications
-------------------------------------------------------------------------------
CREATE TABLE Notification (
    notif_id     INT IDENTITY(1,1) PRIMARY KEY,
    recipient_id INT NOT NULL REFERENCES Person(person_id),
    message      VARCHAR(500) NOT NULL,
    category     VARCHAR(30)  NOT NULL DEFAULT 'General'
                 CHECK (category IN ('General', 'Application', 'Interview', 'Visit', 'Agreement',
                                     'Deadline', 'Research', 'Account')),
    urgency      VARCHAR(20)  NOT NULL DEFAULT 'Normal' CHECK (urgency IN ('Low', 'Normal', 'High', 'Urgent')),
    created_at   DATETIME NOT NULL DEFAULT GETDATE(),
    is_read      BIT NOT NULL DEFAULT 0,
    read_at      DATETIME NULL
);
GO

/* ============================================================================
   PART 2 - HELPER VIEWS (used by several functions)
   ============================================================================ */

-- one row per (person, role) - a person can hold several roles
CREATE VIEW PersonRoleView AS
    SELECT person_id, 'Student'                AS role_name FROM Student
    UNION ALL SELECT person_id, 'GIUAcademic'            FROM GIUAcademic
    UNION ALL SELECT person_id, 'CooperationCoordinator' FROM CooperationCoordinator
    UNION ALL SELECT person_id, 'ProgramCoordinator'     FROM ProgramCoordinator
    UNION ALL SELECT person_id, 'PartnerProfessor'       FROM PartnerProfessor
    UNION ALL SELECT person_id, 'CompanyRepresentative'  FROM CompanyRepresentative
    UNION ALL SELECT person_id, 'TopicProvider'          FROM TopicProvider
    UNION ALL SELECT person_id, 'Interviewer'            FROM Interviewer
    UNION ALL SELECT person_id, 'SystemAdmin'            FROM SystemAdmin;
GO

-- the partner university an opportunity belongs to: through its agreement,
-- otherwise through the hosting / sending university of the subtype
CREATE VIEW OpportunityPartnerView AS
    SELECT o.opp_id,
           COALESCE(a.partner_uni_id, sp.host_uni_id, mp.host_uni_id, mp.sending_uni_id) AS partner_uni_id
    FROM Opportunity o
    LEFT JOIN CooperationAgreement a ON a.agreement_id = o.agreement_id
    LEFT JOIN ShortProgram sp        ON sp.opp_id = o.opp_id
    LEFT JOIN MobilityProgram mp     ON mp.opp_id = o.opp_id;
GO

/* ============================================================================
   PART 3 - SAMPLE DATA
   All dates are relative to today (@t) so that "open", "upcoming" and
   "expiring" data stays valid whenever the script is executed.
   Ids are inserted explicitly (IDENTITY_INSERT) so that they are easy to
   reference in the test block and in the website demo.
   ============================================================================ */
SET NOCOUNT ON;
DECLARE @t   DATE     = CAST(GETDATE() AS DATE);
DECLARE @now DATETIME = GETDATE();

-------------------------------------------------------------------------------
-- Catalogue
-------------------------------------------------------------------------------
SET IDENTITY_INSERT Faculty ON;
INSERT INTO Faculty (faculty_id, name, description) VALUES
 (1, 'Informatics and Computer Science', 'Computer science, data science and software engineering'),
 (2, 'Business Administration',          'Management, marketing and business informatics'),
 (3, 'Engineering',                      'Mechatronics and electrical engineering'),
 (4, 'Pharmacy and Biotechnology',       'Pharmaceutical sciences');
SET IDENTITY_INSERT Faculty OFF;

SET IDENTITY_INSERT Department ON;
INSERT INTO Department (dept_id, name, description, faculty_id) VALUES
 (1, 'Computer Science',          'Core computer science', 1),
 (2, 'Data Science',              'Data science and artificial intelligence', 1),
 (3, 'Management',                'General management', 2),
 (4, 'Mechatronics',              'Mechatronics engineering', 3),
 (5, 'Pharmaceutical Sciences',   'Pharmacy', 4);
SET IDENTITY_INSERT Department OFF;

SET IDENTITY_INSERT Program ON;
INSERT INTO Program (program_id, name, degree_level, total_credit_hours, description, dept_id) VALUES
 (1, 'BSc Computer Science',            'Bachelor', 180, 'Bachelor in computer science',            1),
 (2, 'MSc Data Science',                'Master',   120, 'Master in data science and AI',           2),
 (3, 'BSc Business Administration',     'Bachelor', 180, 'Bachelor in business administration',     3),
 (4, 'BSc Mechatronics Engineering',    'Bachelor', 200, 'Bachelor in mechatronics engineering',    4),
 (5, 'BSc Pharmacy',                    'Bachelor', 200, 'Bachelor in pharmacy',                    5);
SET IDENTITY_INSERT Program OFF;

SET IDENTITY_INSERT Field ON;
INSERT INTO Field (field_id, name, description) VALUES
 (1, 'Computer Science',      'Computing, software and systems'),
 (2, 'Data Science and AI',   'Data analysis, machine learning and AI'),
 (3, 'Business and Management','Business, management and economics'),
 (4, 'Engineering',           'Mechanical, electrical and mechatronics engineering'),
 (5, 'Life Sciences',         'Pharmacy, biology and medicine');
SET IDENTITY_INSERT Field OFF;

INSERT INTO ProgramField (program_id, field_id) VALUES
 (1, 1), (1, 2), (2, 2), (2, 1), (3, 3), (4, 4), (4, 1), (5, 5);

SET IDENTITY_INSERT ResearchArea ON;
INSERT INTO ResearchArea (area_id, name, description, field_id) VALUES
 (1, 'Machine Learning',            'Learning from data',                       2),
 (2, 'Cyber Security',              'Security and privacy of systems',          1),
 (3, 'Software Engineering',        'Engineering of software systems',          1),
 (4, 'Supply Chain Management',     'Logistics and supply chains',              3),
 (5, 'Robotics',                    'Robots and autonomous systems',            4),
 (6, 'Drug Delivery',               'Pharmaceutical drug delivery systems',     5),
 (7, 'Natural Language Processing', 'Understanding and generating language',    2);
SET IDENTITY_INSERT ResearchArea OFF;

SET IDENTITY_INSERT Course ON;
INSERT INTO Course (course_id, code, title, credit_hours, level, program_id) VALUES
 (1,  'CSEN101', 'Introduction to Programming',  4, 1, 1),
 (2,  'CSEN201', 'Data Structures and Algorithms',4, 2, 1),
 (3,  'CSEN301', 'Databases I',                  4, 3, 1),
 (4,  'CSEN401', 'Machine Learning',             4, 4, 1),
 (5,  'DS501',   'Advanced Machine Learning',    6, 1, 2),
 (6,  'BA101',   'Principles of Management',     3, 1, 3),
 (7,  'BA201',   'Marketing',                    3, 2, 3),
 (8,  'MCTR101', 'Engineering Mechanics',        4, 1, 4),
 (9,  'MCTR301', 'Control Systems',              4, 3, 4),
 (10, 'PHAR101', 'Pharmaceutical Chemistry',     4, 1, 5),
 (11, 'CSEN202', 'Software Engineering',         4, 2, 1);
SET IDENTITY_INSERT Course OFF;

INSERT INTO Prerequisite (course_id, prereq_course_id) VALUES
 (2, 1), (3, 2), (4, 2), (5, 4), (7, 6), (9, 8), (11, 1);

SET IDENTITY_INSERT Skill ON;
INSERT INTO Skill (skill_id, name, category, description) VALUES
 (1, 'Python',             'Programming',   'Python programming'),
 (2, 'Java',               'Programming',   'Java programming'),
 (3, 'SQL',                'Databases',     'Relational databases and SQL'),
 (4, 'Machine Learning',   'Data Science',  'Building ML models'),
 (5, 'Project Management', 'Management',    'Planning and running projects'),
 (6, 'Public Speaking',    'Soft Skills',   'Presenting to an audience'),
 (7, 'German Language',    'Language',      'Working knowledge of German'),
 (8, 'Data Analysis',      'Data Science',  'Analysing and visualising data');
SET IDENTITY_INSERT Skill OFF;

-------------------------------------------------------------------------------
-- Partner universities
-------------------------------------------------------------------------------
SET IDENTITY_INSERT PartnerUniversity ON;
INSERT INTO PartnerUniversity (uni_id, name, country, city, description, partnership_status, contact_info) VALUES
 (1, 'Technical University of Berlin', 'Germany', 'Berlin',    'Large technical university in Berlin',      'Active',      'international@tu-berlin.example'),
 (2, 'Politecnico di Milano',          'Italy',   'Milan',     'Technical university in Milan',            'Active',      'exchange@polimi.example'),
 (3, 'University of Stuttgart',        'Germany', 'Stuttgart', 'Research university in Stuttgart',         'Active',      'partners@uni-stuttgart.example'),
 (4, 'RWTH Aachen University',         'Germany', 'Aachen',    'Technical university - talks in progress', 'Prospective', 'international@rwth.example');
SET IDENTITY_INSERT PartnerUniversity OFF;

SET IDENTITY_INSERT PartnerDepartment ON;
INSERT INTO PartnerDepartment (pdept_id, name, description, partner_uni_id) VALUES
 (1, 'Electrical Engineering and Computer Science', 'Faculty IV', 1),
 (2, 'Mechanical Engineering',                      'Faculty V',  1),
 (3, 'Computer Engineering',                        'DEIB',       2),
 (4, 'Business School',                             'Management', 3);
SET IDENTITY_INSERT PartnerDepartment OFF;

SET IDENTITY_INSERT PartnerProgram ON;
INSERT INTO PartnerProgram (pprog_id, name, degree_level, description, pdept_id) VALUES
 (1, 'MSc Computer Science',         'Master',   'Master in computer science',   1),
 (2, 'BSc Mechanical Engineering',   'Bachelor', 'Bachelor in mechanical eng.',  2),
 (3, 'MSc Computer Engineering',     'Master',   'Master in computer eng.',      3),
 (4, 'MSc International Management', 'Master',   'Master in management',         4);
SET IDENTITY_INSERT PartnerProgram OFF;

INSERT INTO PartnerProgramField (pprog_id, field_id) VALUES (1, 1), (1, 2), (2, 4), (3, 1), (4, 3);

-------------------------------------------------------------------------------
-- Persons (at least two users per role) - passwords are set in 02_MS3_changes.sql
-------------------------------------------------------------------------------
SET IDENTITY_INSERT Person ON;
INSERT INTO Person (person_id, full_name, email, phone, account_status) VALUES
 (1,  'Amira Salem',        'amira.salem@giu.example',            '+20 100 000 0001', 'Active'),
 (2,  'Mohamed Ezz',        'mohamed.ezz@giu.example',            '+20 100 000 0002', 'Active'),
 (3,  'Mariam Hassan',      'mariam.hassan@student.giu.example',  '+20 100 000 0003', 'Active'),
 (4,  'Omar Khaled',        'omar.khaled@student.giu.example',    '+20 100 000 0004', 'Active'),
 (5,  'Laila Mostafa',      'laila.mostafa@student.giu.example',  '+20 100 000 0005', 'Active'),
 (6,  'Youssef Adel',       'youssef.adel@student.giu.example',   '+20 100 000 0006', 'Active'),
 (7,  'Nour Samir',         'nour.samir@student.giu.example',     '+20 100 000 0007', 'Active'),
 (8,  'Dr. Ahmed Fathy',    'ahmed.fathy@giu.example',            '+20 100 000 0008', 'Active'),
 (9,  'Dr. Sara Nabil',     'sara.nabil@giu.example',             '+20 100 000 0009', 'Active'),
 (10, 'Dr. Karim Youssef',  'karim.youssef@giu.example',          '+20 100 000 0010', 'Active'),
 (11, 'Dr. Hana Ali',       'hana.ali@giu.example',               '+20 100 000 0011', 'Active'),
 (12, 'Klaus Weber',        'klaus.weber@tu-berlin.example',      '+49 30 000 0012',  'Active'),
 (13, 'Anna Schmidt',       'anna.schmidt@tu-berlin.example',     '+49 30 000 0013',  'Active'),
 (14, 'Marco Rossi',        'marco.rossi@polimi.example',         '+39 02 000 0014',  'Active'),
 (15, 'Jana Fischer',       'jana.fischer@siemens.example',       '+49 89 000 0015',  'Active'),
 (16, 'Tarek Mansour',      'tarek.mansour@vodafone.example',     '+20 100 000 0016', 'Active'),
 (17, 'Hady Nasser',        'hady.nasser@student.giu.example',    '+20 100 000 0017', 'Suspended');
SET IDENTITY_INSERT Person OFF;

INSERT INTO SystemAdmin (person_id) VALUES (1), (2);

INSERT INTO Student (person_id, student_no, current_semester, gpa, language_level, cv, program_id) VALUES
 (3,  '13-1001', 7, 1.30, 'B2', 'cv/mariam_hassan.pdf',  1),
 (4,  '13-1002', 5, 2.10, 'B1', 'cv/omar_khaled.pdf',    1),
 (5,  '13-1003', 6, 1.80, 'C1', 'cv/laila_mostafa.pdf',  3),
 (6,  '13-1004', 7, 2.50, 'B1', 'cv/youssef_adel.pdf',   4),
 (7,  '13-1005', 2, 1.10, 'C1', 'cv/nour_samir.pdf',     2),
 (17, '13-1006', 3, 2.70, 'A2', NULL,                    1);

INSERT INTO StudentCompletedCourse (student_id, course_id) VALUES
 (3, 1), (3, 2), (3, 3), (3, 4), (3, 11),
 (4, 1), (4, 2), (4, 3),
 (5, 6), (5, 7),
 (6, 8), (6, 9),
 (7, 1), (7, 2), (7, 4), (7, 5),
 (17, 1);

INSERT INTO StudentSkill (student_id, skill_id) VALUES
 (3, 1), (3, 3), (3, 4), (3, 7),
 (4, 1), (4, 2), (4, 3),
 (5, 5), (5, 6), (5, 8),
 (6, 1),
 (7, 1), (7, 4), (7, 7), (7, 8),
 (17, 2);

INSERT INTO StudentInterest (student_id, interest) VALUES
 (3, 'Artificial Intelligence'), (3, 'Studying in Germany'), (5, 'Entrepreneurship'), (7, 'Healthcare AI');

INSERT INTO GIUAcademic (person_id, academic_rank, dept_id) VALUES
 (8, 'Professor', 1), (9, 'Associate Professor', 2), (10, 'Assistant Professor', 3), (11, 'Professor', 4);

INSERT INTO CooperationCoordinator (person_id) VALUES (8), (10);
INSERT INTO ProgramCoordinator     (person_id) VALUES (9), (10);

INSERT INTO PartnerProfessor (person_id, title, pdept_id) VALUES
 (12, 'Prof. Dr.', 1), (13, 'Prof. Dr.-Ing.', 2), (14, 'Professor', 3);

INSERT INTO CompanyRepresentative (person_id, company_name, sector, position, location) VALUES
 (15, 'Siemens AG',     'Industrial Technology', 'HR Manager',              'Munich'),
 (16, 'Vodafone Egypt', 'Telecommunications',    'Talent Acquisition Lead', 'Cairo');

INSERT INTO TopicProvider (person_id) VALUES (8), (9), (12), (15);

SET IDENTITY_INSERT Interviewer ON;
INSERT INTO Interviewer (interviewer_id, person_id, role) VALUES
 (1, 8,  'Technical Interviewer'),
 (2, 11, 'Panel Member'),
 (3, 12, 'Partner Interviewer'),
 (4, 15, 'Industry Interviewer');
SET IDENTITY_INSERT Interviewer OFF;

INSERT INTO AcademicResearchInterest (academic_id, area_id) VALUES
 (8, 1), (8, 2), (8, 7), (9, 1), (9, 3), (9, 7), (10, 4), (11, 5);
INSERT INTO PartnerResearchInterest (partner_prof_id, area_id) VALUES
 (12, 1), (12, 3), (12, 7), (13, 5), (14, 1), (14, 2);

-------------------------------------------------------------------------------
-- Cooperation agreements
-------------------------------------------------------------------------------
SET IDENTITY_INSERT CooperationAgreement ON;
INSERT INTO CooperationAgreement (agreement_id, title, scope, start_date, end_date, status, agreement_type, partner_uni_id, coordinator_id) VALUES
 (1, 'GIU - TU Berlin Student Exchange Agreement',     'Semester exchange for CS students',       DATEADD(DAY, -400, @t),  DATEADD(DAY, 20, @t),   'Active',  'Mobility',   1, 8),
 (2, 'GIU - TU Berlin Joint AI Research Agreement',    'Joint research in AI and NLP',            DATEADD(DAY, -200, @t),  DATEADD(DAY, 700, @t),  'Active',  'Research',   1, 8),
 (3, 'GIU - Politecnico di Milano Double Degree',      'Double degree in mechatronics',           DATEADD(DAY, -100, @t),  DATEADD(DAY, 1000, @t), 'Active',  'Mobility',   2, 10),
 (4, 'GIU - University of Stuttgart MoU',              'General academic cooperation',            DATEADD(DAY, -30, @t),   DATEADD(DAY, 60, @t),   'Active',  'GeneralMoU', 3, 10),
 (5, 'GIU - Politecnico di Milano Exchange 2024',      'Exchange semester for 2024/2025',         DATEADD(DAY, -1200, @t), DATEADD(DAY, -100, @t), 'Expired', 'Mobility',   2, 10);
SET IDENTITY_INSERT CooperationAgreement OFF;

INSERT INTO MobilityAgreement (agreement_id, exchange_terms, double_degree_terms, seat_quota, tuition_arrangement) VALUES
 (1, 'One semester, tuition waiver at host', NULL,                                   5, 'Students pay GIU tuition only'),
 (3, NULL,                                   'Two semesters at each university',     3, 'Tuition shared 50/50'),
 (5, 'One semester exchange',                NULL,                                   4, 'Tuition waiver at host');
INSERT INTO ResearchAgreement (agreement_id, ip_terms, funding_framework) VALUES
 (2, 'Joint ownership of results', 'Each side funds its own researchers; joint grant applications');
INSERT INTO GeneralMoU (agreement_id, intent, collab_scope, renewal_terms) VALUES
 (4, 'Explore future exchange and research cooperation', 'Business and engineering', 'Renewable every 2 years');

INSERT INTO AgreementProgram (agreement_id, program_id) VALUES (1, 1), (1, 2), (3, 4), (5, 1);
INSERT INTO AgreementSemester (agreement_id, semester) VALUES (1, 'Winter'), (1, 'Summer'), (3, 'Winter'), (5, 'Winter');
INSERT INTO AgreementResearchArea (agreement_id, area_id) VALUES (2, 1), (2, 7);

-------------------------------------------------------------------------------
-- Opportunities (every type, open and closed)
-------------------------------------------------------------------------------
SET IDENTITY_INSERT Opportunity ON;
INSERT INTO Opportunity (opp_id, title, description, app_open_date, app_close_date, capacity, location_mode, status, opp_type, agreement_id) VALUES
 (1,  'AI Summer School Berlin',                         'Two-week summer school on applied AI at TU Berlin',      DATEADD(DAY, -10, @t),   DATEADD(DAY, 25, @t),  3,  'Onsite', 'Open',   'ShortProgram',      2),
 (2,  'GIU Winter School on Entrepreneurship',           'One-week winter school on founding a start-up',          DATEADD(DAY, -5, @t),    DATEADD(DAY, 40, @t),  20, 'Hybrid', 'Open',   'ShortProgram',      NULL),
 (3,  'Exchange Semester at TU Berlin',                  'Spend one semester at TU Berlin',                        DATEADD(DAY, -20, @t),   DATEADD(DAY, 10, @t),  1,  'Onsite', 'Open',   'MobilityProgram',   1),
 (4,  'Double Degree with Politecnico di Milano',        'Earn degrees from GIU and Politecnico di Milano',        DATEADD(DAY, -30, @t),   DATEADD(DAY, 60, @t),  2,  'Onsite', 'Open',   'MobilityProgram',   3),
 (5,  'Explainable Machine Learning for Medical Imaging','Bachelor thesis on explainable deep learning',           DATEADD(DAY, -15, @t),   DATEADD(DAY, 30, @t),  2,  'Hybrid', 'Open',   'ThesisTopic',       2),
 (6,  'Secure Federated Learning',                       'Bachelor/master thesis on privacy in federated learning',DATEADD(DAY, -15, @t),   DATEADD(DAY, 45, @t),  1,  'Online', 'Open',   'ThesisTopic',       NULL),
 (7,  'Siemens Industrial AI Internship',                'Six-month internship in industrial AI',                  DATEADD(DAY, -10, @t),   DATEADD(DAY, 20, @t),  2,  'Onsite', 'Open',   'IndustryPlacement', NULL),
 (8,  'Vodafone Marketing Analytics Placement',          'Placement in the marketing analytics team',              DATEADD(DAY, -60, @t),   DATEADD(DAY, -5, @t),  1,  'Onsite', 'Closed', 'IndustryPlacement', NULL),
 (9,  'Robotics Workshop Milan',                         'Five-day robotics workshop',                             DATEADD(DAY, -300, @t),  DATEADD(DAY, -250, @t),10, 'Onsite', 'Closed', 'ShortProgram',      5),
 (10, 'Exchange Semester at Politecnico di Milano (2025)','Exchange semester in Milan',                            DATEADD(DAY, -700, @t),  DATEADD(DAY, -600, @t),4,  'Onsite', 'Closed', 'MobilityProgram',   5),
 (11, 'Data Engineering Internship',                     'General opportunity - not yet offered by a company',     DATEADD(DAY, -2, @t),    DATEADD(DAY, 30, @t),  3,  'Hybrid', 'Open',   NULL,                NULL),
 (12, 'Robot Path Planning in Smart Factories',          'Thesis on path planning for factory robots',             DATEADD(DAY, -5, @t),    DATEADD(DAY, 35, @t),  1,  'Onsite', 'Open',   'ThesisTopic',       NULL),
 (13, 'Exchange Semester at TU Berlin (2024)',           'Exchange semester in Berlin',                            DATEADD(DAY, -1000, @t), DATEADD(DAY, -900, @t),3,  'Onsite', 'Closed', 'MobilityProgram',   NULL);
SET IDENTITY_INSERT Opportunity OFF;

INSERT INTO ShortProgram (opp_id, duration, location, hosting_arrangements, host_uni_id) VALUES
 (1, '2 weeks', 'TU Berlin campus, Berlin',      'Dorm accommodation provided by TU Berlin', 1),
 (2, '1 week',  'GIU campus',                    'Hybrid sessions, lunch provided',          NULL),
 (9, '5 days',  'Politecnico di Milano, Milan',  'Hotel accommodation arranged by GIU',      2);

INSERT INTO MobilityProgram (opp_id, mobility_type, duration, sending_uni_id, host_uni_id) VALUES
 (3,  'Exchange',      '1 semester',  NULL, 1),
 (4,  'Double Degree', '2 semesters', NULL, 2),
 (10, 'Exchange',      '1 semester',  NULL, 2),
 (13, 'Exchange',      '1 semester',  NULL, 1);

INSERT INTO ThesisTopic (opp_id, provider_id, expected_outcomes, funding_info, travel_info, accommodation_info, supervisor_id, co_supervisor_id) VALUES
 (5,  8,  'A prototype and a paper draft',      'Funded by the joint AI agreement', 'One research stay in Berlin', 'Guest house', 8,  12),
 (6,  9,  'An evaluated FL prototype',          NULL,                               NULL,                          NULL,          9,  NULL),
 (12, 15, 'A path planning simulator',          'Siemens student stipend',          'Visits to Siemens Munich',    'Provided',    11, 13);

INSERT INTO IndustryPlacement (opp_id, offered_by_rep_id) VALUES (7, 15), (8, 16);

INSERT INTO OpportunityField (opp_id, field_id) VALUES
 (1, 2), (2, 3), (3, 1), (4, 4), (5, 2), (6, 1), (7, 2), (12, 4);
INSERT INTO OpportunityEligibleProgram (opp_id, program_id) VALUES
 (1, 1), (1, 2), (2, 3), (3, 1), (4, 4), (5, 1), (5, 2), (6, 1), (6, 2), (7, 1), (7, 2), (7, 4), (10, 1), (12, 4), (13, 1);
INSERT INTO OpportunityPrerequisite (opp_id, course_id) VALUES (1, 2), (3, 3), (4, 9), (5, 4);
INSERT INTO OpportunityRequiredSkill (opp_id, skill_id) VALUES
 (1, 1), (3, 3), (5, 1), (5, 4), (6, 1), (7, 1), (7, 8), (11, 1), (11, 3);
INSERT INTO OpportunityLanguageRequirement (opp_id, language_req) VALUES
 (1, 'English B2'), (3, 'German B1'), (3, 'English B2'), (4, 'English B2'), (7, 'German B2');
INSERT INTO OpportunityRelevantDate (opp_id, relevant_date) VALUES
 (1, DATEADD(DAY, 60, @t)), (3, DATEADD(DAY, 40, @t)), (4, DATEADD(DAY, 250, @t)), (7, DATEADD(DAY, 35, @t));
INSERT INTO ThesisArea (opp_id, area_id) VALUES (5, 1), (6, 2), (6, 1), (12, 5);

-------------------------------------------------------------------------------
-- Applications (every status), documents, interviews
-------------------------------------------------------------------------------
SET IDENTITY_INSERT Application ON;
INSERT INTO Application (app_id, student_id, opp_id, info, app_date, status, decision_date) VALUES
 (1,  3, 1,  'I want to deepen my AI knowledge.',          DATEADD(DAY, -8, @now),   'Pending',   NULL),
 (2,  4, 1,  'Interested in the summer school.',           DATEADD(DAY, -9, @now),   'Rejected',  DATEADD(DAY, -3, @now)),
 (3,  3, 3,  'Exchange semester in Berlin.',               DATEADD(DAY, -18, @now),  'Accepted',  DATEADD(DAY, -15, @now)),
 (4,  4, 3,  'I would love to study in Berlin.',           DATEADD(DAY, -12, @now),  'Pending',   NULL),
 (5,  5, 2,  'I plan to found a start-up.',                DATEADD(DAY, -4, @now),   'Pending',   NULL),
 (6,  6, 4,  'Double degree in mechatronics.',             DATEADD(DAY, -25, @now),  'Accepted',  DATEADD(DAY, -10, @now)),
 (7,  7, 5,  'My master focuses on medical AI.',           DATEADD(DAY, -14, @now),  'Accepted',  DATEADD(DAY, -8, @now)),
 (8,  7, 6,  'Also interested in federated learning.',     DATEADD(DAY, -13, @now),  'Pending',   NULL),
 (9,  3, 10, 'Exchange in Milan.',                         DATEADD(DAY, -650, @now), 'Accepted',  DATEADD(DAY, -620, @now)),
 (10, 4, 10, 'Exchange in Milan.',                         DATEADD(DAY, -648, @now), 'Accepted',  DATEADD(DAY, -620, @now)),
 (11, 5, 9,  'Robotics for business.',                     DATEADD(DAY, -280, @now), 'Accepted',  DATEADD(DAY, -260, @now)),
 (12, 6, 9,  'Robotics workshop.',                         DATEADD(DAY, -275, @now), 'Withdrawn', NULL),
 (13, 3, 13, 'Exchange in Berlin 2024.',                   DATEADD(DAY, -950, @now), 'Accepted',  DATEADD(DAY, -920, @now)),
 (14, 7, 7,  'Industrial AI internship.',                  DATEADD(DAY, -6, @now),   'Pending',   NULL),
 (15, 5, 8,  'Marketing analytics.',                       DATEADD(DAY, -40, @now),  'Rejected',  DATEADD(DAY, -4, @now)),
 (16, 3, 5,  'Thesis in explainable ML.',                  DATEADD(DAY, -7, @now),   'Pending',   NULL);
SET IDENTITY_INSERT Application OFF;

INSERT INTO ApplicationDocument (app_id, doc_type, file_ref) VALUES
 (1, 'CV', 'docs/app1_cv.pdf'), (1, 'Motivation Letter', 'docs/app1_motivation.pdf'),
 (3, 'CV', 'docs/app3_cv.pdf'), (3, 'Transcript', 'docs/app3_transcript.pdf'), (3, 'Language Certificate', 'docs/app3_goethe_b1.pdf'),
 (4, 'CV', 'docs/app4_cv.pdf'),
 (7, 'CV', 'docs/app7_cv.pdf'), (7, 'Transcript', 'docs/app7_transcript.pdf'),
 (14, 'CV', 'docs/app14_cv.pdf');

SET IDENTITY_INSERT Interview ON;
INSERT INTO Interview (interview_id, app_id, interview_date, interview_time, location_mode, outcome, notes) VALUES
 (1, 1,  DATEADD(DAY, 3, @t),   '10:00', 'Online', NULL,     NULL),
 (2, 3,  DATEADD(DAY, -20, @t), '11:00', 'Onsite', 'Passed', 'Strong motivation and solid database knowledge.'),
 (3, 7,  DATEADD(DAY, -10, @t), '09:30', 'Hybrid', 'Passed', 'Excellent machine learning background.'),
 (4, 8,  DATEADD(DAY, 5, @t),   '14:00', 'Online', NULL,     NULL),
 (5, 2,  DATEADD(DAY, -6, @t),  '12:00', 'Online', 'Failed', 'Programming level below expectations.'),
 (6, 14, DATEADD(DAY, 7, @t),   '13:00', 'Onsite', NULL,     NULL),
 (7, 16, DATEADD(DAY, 4, @t),   '15:00', 'Online', NULL,     NULL);
SET IDENTITY_INSERT Interview OFF;

INSERT INTO InterviewAssignment (interview_id, interviewer_id) VALUES
 (1, 1), (2, 1), (2, 2), (3, 1), (3, 3), (4, 2), (5, 1), (6, 4), (7, 3);

-------------------------------------------------------------------------------
-- Participations, course equivalencies
-------------------------------------------------------------------------------
SET IDENTITY_INSERT Participation ON;
INSERT INTO Participation (part_id, app_id, part_type, start_date, end_date) VALUES
 (1, 3,  'Mobility', DATEADD(DAY, 40, @t),   DATEADD(DAY, 200, @t)),
 (2, 6,  'Mobility', DATEADD(DAY, 250, @t),  DATEADD(DAY, 600, @t)),
 (3, 9,  'Mobility', DATEADD(DAY, -550, @t), DATEADD(DAY, -400, @t)),
 (4, 10, 'Mobility', DATEADD(DAY, -550, @t), DATEADD(DAY, -400, @t)),
 (5, 13, 'Mobility', DATEADD(DAY, -850, @t), DATEADD(DAY, -700, @t)),
 (6, 11, 'Program',  DATEADD(DAY, -240, @t), DATEADD(DAY, -235, @t)),
 (7, 7,  'Program',  DATEADD(DAY, -5, @t),   DATEADD(DAY, 200, @t));
SET IDENTITY_INSERT Participation OFF;

INSERT INTO StudentMobility (part_id, pre_travel_status, during_status, post_status, final_outcome) VALUES
 (1, 'Visa Applied', 'Not Started', 'Not Started',          NULL),
 (2, 'Not Started',  'Not Started', 'Not Started',          NULL),
 (3, 'Completed',    'Completed',   'Completed',            'Completed the semester successfully (30 ECTS).'),
 (4, 'Completed',    'Completed',   'Credits Under Review', NULL),
 (5, 'Completed',    'Completed',   'Completed',            'Completed with distinction.');

INSERT INTO ProgramParticipation (part_id, payment_status, visa_status, travel_status) VALUES
 (6, 'Paid',         'Approved',     'Completed'),
 (7, 'Not Required', 'Not Required', 'Not Required');

INSERT INTO CourseEquivalency (part_id, host_course_title, host_credits, transferred_credits, giu_course_id, approval_status) VALUES
 (3, 'Advanced Database Systems',         6.0, 4.0, 3,  'Approved'),
 (3, 'Distributed Software Engineering',  6.0, 4.0, 11, 'Approved'),
 (4, 'Machine Learning Lab',              6.0, 4.0, 4,  'Pending'),
 (5, 'Software Project',                  8.0, 4.0, 11, 'Rejected'),
 (5, 'Algorithms and Data Structures',    6.0, 4.0, 2,  'Approved');

-------------------------------------------------------------------------------
-- Funding
-------------------------------------------------------------------------------
SET IDENTITY_INSERT FundingOpportunity ON;
INSERT INTO FundingOpportunity (fund_id, title, type, provider, amount, deadline, status, description) VALUES
 (1, 'DAAD Exchange Scholarship',  'Scholarship',   'DAAD',               934.00,   DATEADD(DAY, 30, @t),   'Open',   'Monthly scholarship for exchange students in Germany'),
 (2, 'Erasmus+ Mobility Grant',    'Grant',         'European Commission',5000.00,  DATEADD(DAY, 60, @t),   'Open',   'Grant for student mobility in Europe'),
 (3, 'GIU Research Seed Fund',     'ResearchGrant', 'GIU',                20000.00, DATEADD(DAY, 90, @t),   'Open',   'Seed funding for joint research projects'),
 (4, 'Siemens Travel Grant 2025',  'TravelGrant',   'Siemens AG',         1500.00,  DATEADD(DAY, -300, @t), 'Closed', 'Travel grant for interns'),
 (5, 'Conference Travel Grant',    'TravelGrant',   'GIU',                1200.00,  DATEADD(DAY, 45, @t),   'Open',   'Travel support for conference presentations');
SET IDENTITY_INSERT FundingOpportunity OFF;

INSERT INTO MobilityFunding (fund_id, part_id) VALUES (1, 3), (2, 1);

-------------------------------------------------------------------------------
-- Professor visits, agenda, outcomes
-------------------------------------------------------------------------------
SET IDENTITY_INSERT ProfessorVisit ON;
INSERT INTO ProfessorVisit (visit_id, partner_prof_id, host_faculty_id, coordinator_id, agreement_id, start_date, end_date, purpose, travel_arr, accommodation_arr, status, follow_up_report) VALUES
 (1, 12, 1, 8,  2, DATEADD(DAY, 15, @t),   DATEADD(DAY, 20, @t),   'Guest lectures and joint NLP research meeting', 'Flight booked by GIU', 'Campus guest house', 'Scheduled', NULL),
 (2, 13, 3, 8,  1, DATEADD(DAY, -60, @t),  DATEADD(DAY, -55, @t),  'Robotics seminar and lab collaboration',        'Flight booked by TU Berlin', 'Hotel near campus', 'Completed', 'Very productive visit; joint workshop planned.'),
 (3, 14, 1, 10, 3, DATEADD(DAY, 45, @t),   DATEADD(DAY, 50, @t),   'Discuss double degree curriculum',              NULL, NULL, 'Requested', NULL),
 (4, 12, 1, 8,  1, DATEADD(DAY, -200, @t), DATEADD(DAY, -195, @t), 'Software engineering guest lecture',            'Flight booked by GIU', 'Campus guest house', 'Completed', 'Students rated the lecture very highly.');
SET IDENTITY_INSERT ProfessorVisit OFF;

INSERT INTO AgendaItem (visit_id, seq_no, activity_type, title, date_time, location, audience) VALUES
 (1, 1, 'Lecture',   'Introduction to Neural NLP',          DATEADD(HOUR, 10, CAST(DATEADD(DAY, 15, @t)   AS DATETIME)), 'Lecture Hall A',   'Undergraduate students'),
 (1, 2, 'Meeting',   'Joint research meeting - AI Lab',     DATEADD(HOUR, 13, CAST(DATEADD(DAY, 16, @t)   AS DATETIME)), 'Room C3.12',       'Faculty members'),
 (1, 3, 'Workshop',  'Thesis supervision workshop',         DATEADD(HOUR, 9,  CAST(DATEADD(DAY, 17, @t)   AS DATETIME)), 'Lab 2',            'Thesis students'),
 (2, 1, 'Seminar',   'Robotics in Smart Manufacturing',     DATEADD(HOUR, 11, CAST(DATEADD(DAY, -59, @t)  AS DATETIME)), 'Hall E',           'Engineering students'),
 (2, 2, 'Lab Visit', 'Mechatronics lab tour',               DATEADD(HOUR, 10, CAST(DATEADD(DAY, -58, @t)  AS DATETIME)), 'Mechatronics Lab', 'Faculty members'),
 (4, 1, 'Lecture',   'Software Engineering at Scale',       DATEADD(HOUR, 10, CAST(DATEADD(DAY, -199, @t) AS DATETIME)), 'Hall B',           'Students');

INSERT INTO VisitOutcome (visit_id, outcome) VALUES
 (2, 'Agreed to organise a joint robotics workshop'),
 (2, 'Two students nominated for the exchange program'),
 (4, 'Draft of a joint AI research agreement prepared');

-------------------------------------------------------------------------------
-- Research projects
-------------------------------------------------------------------------------
SET IDENTITY_INSERT ResearchProject ON;
INSERT INTO ResearchProject (project_id, title, description, start_date, end_date, status, res_agreement_id, pi_id) VALUES
 (1, 'Trustworthy AI for Healthcare',            'Explainable and fair ML models for clinical use', DATEADD(DAY, -100, @t), DATEADD(DAY, 600, @t), 'Active',  2,    8),
 (2, 'Robotics for Smart Manufacturing',         'Autonomous robots for flexible factories',        DATEADD(DAY, -20, @t),  DATEADD(DAY, 400, @t), 'Active',  NULL, 11),
 (3, 'Secure Data Sharing in Federated Systems', 'Privacy-preserving federated learning',           DATEADD(DAY, 30, @t),   DATEADD(DAY, 500, @t), 'Planned', 2,    9);
SET IDENTITY_INSERT ResearchProject OFF;

INSERT INTO ProjectArea (project_id, area_id) VALUES (1, 1), (1, 7), (2, 5), (3, 2), (3, 1);
INSERT INTO ProjectGIUParticipant (project_id, academic_id, role) VALUES
 (1, 8, 'Principal Investigator'), (1, 9, 'Co-Investigator'),
 (2, 11, 'Principal Investigator'),
 (3, 9, 'Principal Investigator'), (3, 8, 'Researcher');
INSERT INTO ProjectPartnerParticipant (project_id, partner_prof_id, role) VALUES
 (1, 12, 'Co-Investigator'), (2, 13, 'Researcher'), (3, 14, 'Advisor');
INSERT INTO ProjectDeadline (project_id, deadline) VALUES
 (1, DATEADD(DAY, 20, @t)), (1, DATEADD(DAY, 200, @t)), (2, DATEADD(DAY, 10, @t)), (2, DATEADD(DAY, 120, @t)), (3, DATEADD(DAY, 60, @t));
INSERT INTO ResearchOutput (project_id, type, title, output_date, reference, status) VALUES
 (1, 'Publication', 'Explainable Deep Learning for Medical Imaging: A Survey', DATEADD(DAY, -30, @t), 'doi:10.1234/xai.2026.01', 'Published'),
 (1, 'Deliverable', 'D1.1 Project Management Plan',                           DATEADD(DAY, -80, @t), 'D1.1',                    'Submitted'),
 (1, 'Report',      'Mid-term Progress Report',                               DATEADD(DAY, 60, @t),  NULL,                      'Planned'),
 (2, 'Dataset',     'Smart Factory Sensor Dataset v1',                        DATEADD(DAY, -5, @t),  'zenodo:12345',            'In Progress');
INSERT INTO ProjectFunding (project_id, fund_id) VALUES (1, 3);

-------------------------------------------------------------------------------
-- Notifications
-------------------------------------------------------------------------------
INSERT INTO Notification (recipient_id, message, category, urgency, created_at, is_read, read_at) VALUES
 (3,  'Your application to "Exchange Semester at TU Berlin" was accepted.',            'Application', 'High',   DATEADD(DAY, -15, @now), 1, DATEADD(DAY, -14, @now)),
 (3,  'Interview for "AI Summer School Berlin" scheduled in 3 days (Online, 10:00).',  'Interview',   'High',   DATEADD(DAY, -1, @now),  0, NULL),
 (3,  'Reminder: the DAAD Exchange Scholarship deadline is in 30 days.',               'Deadline',    'Normal', DATEADD(HOUR, -5, @now), 0, NULL),
 (4,  'Your application to "AI Summer School Berlin" was rejected.',                   'Application', 'Normal', DATEADD(DAY, -3, @now),  0, NULL),
 (5,  'Welcome to GIU Germany Connect!',                                               'General',     'Low',    DATEADD(DAY, -30, @now), 1, DATEADD(DAY, -29, @now)),
 (7,  'Your application to "Explainable Machine Learning for Medical Imaging" was accepted.', 'Application', 'High', DATEADD(DAY, -8, @now), 0, NULL),
 (8,  'Agreement "GIU - TU Berlin Student Exchange Agreement" expires in 20 days.',    'Agreement',   'Urgent', DATEADD(HOUR, -2, @now), 0, NULL),
 (9,  'New application received for "Secure Federated Learning".',                     'Application', 'Normal', DATEADD(DAY, -13, @now), 1, DATEADD(DAY, -12, @now)),
 (10, 'Prof. Marco Rossi requested a visit under the double degree agreement.',        'Visit',       'Normal', DATEADD(DAY, -2, @now),  0, NULL),
 (12, 'Your visit to GIU is scheduled. The agenda has 3 items.',                       'Visit',       'Normal', DATEADD(DAY, -4, @now),  0, NULL),
 (15, 'Two students applied to "Siemens Industrial AI Internship".',                   'Application', 'Normal', DATEADD(DAY, -6, @now),  0, NULL),
 (1,  'System maintenance is planned for Sunday night.',                               'General',     'Low',    DATEADD(DAY, -1, @now),  0, NULL);
GO

/* ============================================================================
   PART 4 - SCALAR FUNCTIONS
   Created first because other functions and procedures reuse them.
   ============================================================================ */

-- 3.14  Number of seats left in an opportunity (capacity - accepted applications)
CREATE OR ALTER FUNCTION dbo.GetRemainingCapacity (@opp_id INT)
RETURNS INT
AS
BEGIN
    DECLARE @capacity INT, @accepted INT;
    SELECT @capacity = capacity FROM Opportunity WHERE opp_id = @opp_id;
    IF @capacity IS NULL RETURN NULL;          -- unknown opportunity

    SELECT @accepted = COUNT(*) FROM Application WHERE opp_id = @opp_id AND status = 'Accepted';
    RETURN CASE WHEN @capacity - @accepted < 0 THEN 0 ELSE @capacity - @accepted END;
END;
GO

-- 4.7  1 if the student's program is eligible and all prerequisite courses and
--      required skills are met, otherwise 0.
--      If an opportunity lists no eligible programs, every program is eligible.
CREATE OR ALTER FUNCTION dbo.CheckEligibility (@student_id INT, @opp_id INT)
RETURNS BIT
AS
BEGIN
    DECLARE @program_id INT;
    SELECT @program_id = program_id FROM Student WHERE person_id = @student_id;

    IF @program_id IS NULL OR NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        RETURN 0;

    -- 1) program
    IF EXISTS (SELECT 1 FROM OpportunityEligibleProgram WHERE opp_id = @opp_id)
       AND NOT EXISTS (SELECT 1 FROM OpportunityEligibleProgram
                       WHERE opp_id = @opp_id AND program_id = @program_id)
        RETURN 0;

    -- 2) every prerequisite course must be completed
    IF EXISTS (SELECT 1 FROM OpportunityPrerequisite op
               WHERE op.opp_id = @opp_id
                 AND NOT EXISTS (SELECT 1 FROM StudentCompletedCourse sc
                                 WHERE sc.student_id = @student_id AND sc.course_id = op.course_id))
        RETURN 0;

    -- 3) every required skill must be held
    IF EXISTS (SELECT 1 FROM OpportunityRequiredSkill rs
               WHERE rs.opp_id = @opp_id
                 AND NOT EXISTS (SELECT 1 FROM StudentSkill ss
                                 WHERE ss.student_id = @student_id AND ss.skill_id = rs.skill_id))
        RETURN 0;

    RETURN 1;
END;
GO

-- 8.17  1 if the student has an accepted thesis application, otherwise 0
CREATE OR ALTER FUNCTION dbo.HasAcceptedThesis (@student_id INT)
RETURNS BIT
AS
BEGIN
    IF EXISTS (SELECT 1 FROM Application a
               JOIN ThesisTopic t ON t.opp_id = a.opp_id
               WHERE a.student_id = @student_id AND a.status = 'Accepted')
        RETURN 1;
    RETURN 0;
END;
GO

-- 2.10  Percentage of a mobility agreement's seat quota used by accepted students
CREATE OR ALTER FUNCTION dbo.GetAgreementSeatUsage (@agreement_id INT)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @quota INT, @used INT, @pct DECIMAL(10,2);
    SELECT @quota = seat_quota FROM MobilityAgreement WHERE agreement_id = @agreement_id;
    IF @quota IS NULL RETURN NULL;             -- not a mobility agreement

    SELECT @used = COUNT(*)
    FROM Application a
    JOIN Opportunity o ON o.opp_id = a.opp_id
    WHERE o.agreement_id = @agreement_id AND a.status = 'Accepted';

    SET @pct = @used * 100.0 / @quota;
    RETURN CASE WHEN @pct > 999.99 THEN 999.99 ELSE @pct END;
END;
GO

-- 6.5  Percentage of an opportunity's required skills that the student has
--      (100 when the opportunity requires no skills)
CREATE OR ALTER FUNCTION dbo.GetSkillMatch (@student_id INT, @opp_id INT)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @required INT, @held INT;
    SELECT @required = COUNT(*) FROM OpportunityRequiredSkill WHERE opp_id = @opp_id;
    IF @required = 0 RETURN 100.00;

    SELECT @held = COUNT(*)
    FROM OpportunityRequiredSkill rs
    JOIN StudentSkill ss ON ss.skill_id = rs.skill_id AND ss.student_id = @student_id
    WHERE rs.opp_id = @opp_id;

    RETURN CAST(@held * 100.0 / @required AS DECIMAL(5,2));
END;
GO

-- 3.20  Total approved transferred credits of a mobility
CREATE OR ALTER FUNCTION dbo.GetTransferredCredits (@part_id INT)
RETURNS DECIMAL(5,1)
AS
BEGIN
    DECLARE @total DECIMAL(5,1);
    SELECT @total = ISNULL(SUM(transferred_credits), 0)
    FROM CourseEquivalency
    WHERE part_id = @part_id AND approval_status = 'Approved';
    RETURN @total;
END;
GO

-- 9.2  Number of unread notifications of a person
CREATE OR ALTER FUNCTION dbo.GetUnreadCount (@recipient_id INT)
RETURNS INT
AS
BEGIN
    RETURN (SELECT COUNT(*) FROM Notification WHERE recipient_id = @recipient_id AND is_read = 0);
END;
GO

/* ============================================================================
   PART 5 - TABLE-VALUED FUNCTIONS (inline)
   Note: a function cannot guarantee row order; the caller adds ORDER BY.
   ============================================================================ */

------------------------------- Section 1: System Admin -------------------------

-- 1.1  Complete information of a person, with their roles and role-specific attributes
CREATE OR ALTER FUNCTION dbo.ViewPersonInfo (@person_id INT)
RETURNS TABLE
AS
RETURN
    SELECT p.person_id, p.full_name, p.email, p.phone, p.account_status, p.created_at,
           (SELECT STRING_AGG(r.role_name, ', ') FROM PersonRoleView r WHERE r.person_id = p.person_id) AS roles,
           -- student
           s.student_no, s.current_semester, s.gpa, s.language_level, s.cv,
           sp.name  AS student_program,
           -- GIU academic
           ga.academic_rank,
           gd.name  AS academic_department,
           gf.name  AS academic_faculty,
           -- partner professor
           pp.title AS partner_title,
           pd.name  AS partner_department,
           pu.name  AS partner_university,
           -- company representative
           cr.company_name, cr.sector, cr.position, cr.location,
           -- interviewer
           i.interviewer_id, i.role AS interviewer_role
    FROM Person p
    LEFT JOIN Student s                ON s.person_id = p.person_id
    LEFT JOIN Program sp               ON sp.program_id = s.program_id
    LEFT JOIN GIUAcademic ga           ON ga.person_id = p.person_id
    LEFT JOIN Department gd            ON gd.dept_id = ga.dept_id
    LEFT JOIN Faculty gf               ON gf.faculty_id = gd.faculty_id
    LEFT JOIN PartnerProfessor pp      ON pp.person_id = p.person_id
    LEFT JOIN PartnerDepartment pd     ON pd.pdept_id = pp.pdept_id
    LEFT JOIN PartnerUniversity pu     ON pu.uni_id = pd.partner_uni_id
    LEFT JOIN CompanyRepresentative cr ON cr.person_id = p.person_id
    LEFT JOIN Interviewer i            ON i.person_id = p.person_id
    WHERE p.person_id = @person_id;
GO

-- 1.22  Number of persons and active accounts per role
CREATE OR ALTER FUNCTION dbo.GetUserStatsByRole ()
RETURNS TABLE
AS
RETURN
    SELECT r.role_name AS role,
           COUNT(*) AS number_of_persons,
           SUM(CASE WHEN p.account_status = 'Active' THEN 1 ELSE 0 END) AS active_accounts
    FROM PersonRoleView r
    JOIN Person p ON p.person_id = r.person_id
    GROUP BY r.role_name;
GO

------------------------------- Section 2: Cooperation Coordinator --------------

-- 2.8  Active agreements that end within the next @days_ahead days
CREATE OR ALTER FUNCTION dbo.GetExpiringAgreements (@days_ahead INT)
RETURNS TABLE
AS
RETURN
    SELECT a.agreement_id, a.title AS agreement, pu.name AS partner_university,
           a.agreement_type AS type, a.end_date,
           DATEDIFF(DAY, CAST(GETDATE() AS DATE), a.end_date) AS days_remaining
    FROM CooperationAgreement a
    JOIN PartnerUniversity pu ON pu.uni_id = a.partner_uni_id
    WHERE a.status = 'Active'
      AND a.end_date BETWEEN CAST(GETDATE() AS DATE) AND DATEADD(DAY, @days_ahead, CAST(GETDATE() AS DATE));
GO

-- 2.9  Every agreement with a partner and the opportunities, visits and research projects under it
CREATE OR ALTER FUNCTION dbo.ViewPartnerHistory (@partner_uni_id INT)
RETURNS TABLE
AS
RETURN
    SELECT a.agreement_id, a.title AS agreement, 'Agreement' AS item_type,
           a.agreement_type AS item_subtype, a.title AS item_title,
           a.start_date, a.end_date, a.status
    FROM CooperationAgreement a
    WHERE a.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT a.agreement_id, a.title, 'Opportunity', ISNULL(o.opp_type, 'General'), o.title,
           o.app_open_date, o.app_close_date, o.status
    FROM CooperationAgreement a
    JOIN Opportunity o ON o.agreement_id = a.agreement_id
    WHERE a.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT a.agreement_id, a.title, 'Professor Visit', 'Visit',
           CONCAT(p.full_name, ' - ', v.purpose), v.start_date, v.end_date, v.status
    FROM CooperationAgreement a
    JOIN ProfessorVisit v ON v.agreement_id = a.agreement_id
    JOIN Person p         ON p.person_id = v.partner_prof_id
    WHERE a.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT a.agreement_id, a.title, 'Research Project', 'Research', rp.title,
           rp.start_date, rp.end_date, rp.status
    FROM CooperationAgreement a
    JOIN ResearchProject rp ON rp.res_agreement_id = a.agreement_id
    WHERE a.partner_uni_id = @partner_uni_id;
GO

-- 2.17  Visits that overlap a date range
CREATE OR ALTER FUNCTION dbo.ViewVisitsInPeriod (@start_date DATE, @end_date DATE)
RETURNS TABLE
AS
RETURN
    SELECT v.visit_id, p.full_name AS professor, pu.name AS university, f.name AS host_faculty,
           v.start_date, v.end_date, v.status,
           (SELECT COUNT(*) FROM AgendaItem ai WHERE ai.visit_id = v.visit_id) AS agenda_items
    FROM ProfessorVisit v
    JOIN Person p             ON p.person_id = v.partner_prof_id
    JOIN PartnerProfessor pp  ON pp.person_id = v.partner_prof_id
    JOIN PartnerDepartment pd ON pd.pdept_id = pp.pdept_id
    JOIN PartnerUniversity pu ON pu.uni_id = pd.partner_uni_id
    JOIN Faculty f            ON f.faculty_id = v.host_faculty_id
    WHERE v.start_date <= @end_date AND v.end_date >= @start_date;
GO

-- 2.18  Dashboard row for one faculty
CREATE OR ALTER FUNCTION dbo.GetFacultyDashboard (@faculty_id INT)
RETURNS TABLE
AS
RETURN
    SELECT f.faculty_id, f.name AS faculty,
           (SELECT COUNT(*) FROM Student s
              JOIN Program pr ON pr.program_id = s.program_id
              JOIN Department d ON d.dept_id = pr.dept_id
             WHERE d.faculty_id = f.faculty_id) AS students,
           (SELECT COUNT(*) FROM Application a
              JOIN Student s ON s.person_id = a.student_id
              JOIN Program pr ON pr.program_id = s.program_id
              JOIN Department d ON d.dept_id = pr.dept_id
             WHERE d.faculty_id = f.faculty_id) AS applications,
           (SELECT COUNT(*) FROM Application a
              JOIN Student s ON s.person_id = a.student_id
              JOIN Program pr ON pr.program_id = s.program_id
              JOIN Department d ON d.dept_id = pr.dept_id
             WHERE d.faculty_id = f.faculty_id AND a.status = 'Accepted') AS accepted_applications,
           (SELECT COUNT(*) FROM Participation pa
              JOIN Application a ON a.app_id = pa.app_id
              JOIN Student s ON s.person_id = a.student_id
              JOIN Program pr ON pr.program_id = s.program_id
              JOIN Department d ON d.dept_id = pr.dept_id
             WHERE d.faculty_id = f.faculty_id
               AND CAST(GETDATE() AS DATE) BETWEEN pa.start_date AND pa.end_date) AS active_participations,
           (SELECT COUNT(*) FROM ProfessorVisit v WHERE v.host_faculty_id = f.faculty_id) AS professor_visits,
           (SELECT COUNT(*) FROM ResearchProject rp
              JOIN GIUAcademic g ON g.person_id = rp.pi_id
              JOIN Department d ON d.dept_id = g.dept_id
             WHERE d.faculty_id = f.faculty_id) AS research_projects
    FROM Faculty f
    WHERE f.faculty_id = @faculty_id;
GO

-- 2.19  One row per partner university with its cooperation figures
CREATE OR ALTER FUNCTION dbo.GetPartnerDashboard ()
RETURNS TABLE
AS
RETURN
    SELECT pu.uni_id, pu.name AS partner_university, pu.country, pu.partnership_status,
           (SELECT COUNT(*) FROM CooperationAgreement a
             WHERE a.partner_uni_id = pu.uni_id AND a.status = 'Active') AS active_agreements,
           (SELECT COUNT(*) FROM OpportunityPartnerView op
             WHERE op.partner_uni_id = pu.uni_id) AS opportunities,
           (SELECT COUNT(*) FROM Application a
              JOIN OpportunityPartnerView op ON op.opp_id = a.opp_id
             WHERE op.partner_uni_id = pu.uni_id AND a.status = 'Accepted') AS accepted_students,
           (SELECT COUNT(*) FROM ProfessorVisit v
              JOIN PartnerProfessor pp  ON pp.person_id = v.partner_prof_id
              JOIN PartnerDepartment pd ON pd.pdept_id = pp.pdept_id
             WHERE pd.partner_uni_id = pu.uni_id) AS visits,
           (SELECT COUNT(*) FROM ResearchProject rp
             WHERE EXISTS (SELECT 1 FROM CooperationAgreement a
                           WHERE a.agreement_id = rp.res_agreement_id AND a.partner_uni_id = pu.uni_id)
                OR EXISTS (SELECT 1 FROM ProjectPartnerParticipant ppp
                             JOIN PartnerProfessor pp  ON pp.person_id = ppp.partner_prof_id
                             JOIN PartnerDepartment pd ON pd.pdept_id = pp.pdept_id
                           WHERE ppp.project_id = rp.project_id AND pd.partner_uni_id = pu.uni_id)) AS research_projects
    FROM PartnerUniversity pu;
GO

-- 2.20  Top @top_n partner universities by accepted students
CREATE OR ALTER FUNCTION dbo.GetTopPartners (@top_n INT)
RETURNS TABLE
AS
RETURN
    SELECT TOP (@top_n) pu.uni_id, pu.name AS partner_university, pu.country,
           COUNT(a.app_id) AS accepted_students
    FROM PartnerUniversity pu
    LEFT JOIN OpportunityPartnerView op ON op.partner_uni_id = pu.uni_id
    LEFT JOIN Application a             ON a.opp_id = op.opp_id AND a.status = 'Accepted'
    GROUP BY pu.uni_id, pu.name, pu.country
    ORDER BY COUNT(a.app_id) DESC, pu.name;
GO

-- 2.21  Partner universities ranked by total cooperation activity (RANK window function)
CREATE OR ALTER FUNCTION dbo.RankPartnersByActivity ()
RETURNS TABLE
AS
RETURN
    SELECT x.uni_id, x.partner_university, x.total_activities,
           RANK() OVER (ORDER BY x.total_activities DESC) AS activity_rank
    FROM (
        SELECT pu.uni_id, pu.name AS partner_university,
               (SELECT COUNT(*) FROM CooperationAgreement a WHERE a.partner_uni_id = pu.uni_id)
             + (SELECT COUNT(*) FROM OpportunityPartnerView op WHERE op.partner_uni_id = pu.uni_id)
             + (SELECT COUNT(*) FROM ProfessorVisit v
                  JOIN PartnerProfessor pp  ON pp.person_id = v.partner_prof_id
                  JOIN PartnerDepartment pd ON pd.pdept_id = pp.pdept_id
                 WHERE pd.partner_uni_id = pu.uni_id)
             + (SELECT COUNT(*) FROM ResearchProject rp
                  JOIN CooperationAgreement a ON a.agreement_id = rp.res_agreement_id
                 WHERE a.partner_uni_id = pu.uni_id) AS total_activities
        FROM PartnerUniversity pu
    ) AS x;
GO

-- 2.22  Number of student mobilities per year and the change from the previous year (LAG)
CREATE OR ALTER FUNCTION dbo.GetMobilityTrend ()
RETURNS TABLE
AS
RETURN
    SELECT y.mobility_year AS [year], y.mobilities,
           y.mobilities - LAG(y.mobilities) OVER (ORDER BY y.mobility_year) AS change_from_previous_year
    FROM (
        SELECT YEAR(pa.start_date) AS mobility_year, COUNT(*) AS mobilities
        FROM Participation pa
        JOIN StudentMobility sm ON sm.part_id = pa.part_id
        GROUP BY YEAR(pa.start_date)
    ) AS y;
GO

------------------------------- Section 3: Program Coordinator ------------------

-- 3.10  All applications of an opportunity
CREATE OR ALTER FUNCTION dbo.ViewOpportunityApplications (@opp_id INT)
RETURNS TABLE
AS
RETURN
    SELECT a.app_id, a.student_id, p.full_name AS student_name, pr.name AS program, s.gpa,
           a.app_date AS application_date, a.status, a.decision_date,
           (SELECT COUNT(*) FROM ApplicationDocument d WHERE d.app_id = a.app_id) AS uploaded_documents,
           (SELECT COUNT(*) FROM Interview i WHERE i.app_id = a.app_id) AS interviews,
           (SELECT COUNT(*) FROM Participation pa WHERE pa.app_id = a.app_id) AS has_participation
    FROM Application a
    JOIN Student s  ON s.person_id = a.student_id
    JOIN Person p   ON p.person_id = a.student_id
    JOIN Program pr ON pr.program_id = s.program_id
    WHERE a.opp_id = @opp_id;
GO

-- 3.22  Fill rate of every open opportunity
CREATE OR ALTER FUNCTION dbo.GetOpportunityFillRates ()
RETURNS TABLE
AS
RETURN
    SELECT x.opp_id, x.opportunity, x.type, x.capacity, x.accepted_applications,
           CAST(x.accepted_applications * 100.0 / x.capacity AS DECIMAL(5,2)) AS fill_percentage
    FROM (
        SELECT o.opp_id, o.title AS opportunity, ISNULL(o.opp_type, 'General') AS type, o.capacity,
               (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') AS accepted_applications
        FROM Opportunity o
        WHERE o.status = 'Open'
    ) AS x;
GO

-- 3.23  Pending / accepted / rejected applications per opportunity type
CREATE OR ALTER FUNCTION dbo.GetApplicationStatsByType ()
RETURNS TABLE
AS
RETURN
    SELECT ISNULL(o.opp_type, 'General') AS opportunity_type,
           SUM(CASE WHEN a.status = 'Pending'   THEN 1 ELSE 0 END) AS pending,
           SUM(CASE WHEN a.status = 'Accepted'  THEN 1 ELSE 0 END) AS accepted,
           SUM(CASE WHEN a.status = 'Rejected'  THEN 1 ELSE 0 END) AS rejected,
           SUM(CASE WHEN a.status = 'Withdrawn' THEN 1 ELSE 0 END) AS withdrawn,
           COUNT(*) AS total
    FROM Application a
    JOIN Opportunity o ON o.opp_id = a.opp_id
    GROUP BY ISNULL(o.opp_type, 'General');
GO

------------------------------- Section 4: GIU Academic -------------------------

-- 4.3  Thesis topics supervised by an academic
CREATE OR ALTER FUNCTION dbo.ViewSupervisedTopics (@supervisor_id INT)
RETURNS TABLE
AS
RETURN
    SELECT o.opp_id, o.title AS topic, o.status, cs.full_name AS co_supervisor, o.capacity,
           (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id) AS applications,
           (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') AS accepted_students
    FROM ThesisTopic t
    JOIN Opportunity o  ON o.opp_id = t.opp_id
    LEFT JOIN Person cs ON cs.person_id = t.co_supervisor_id
    WHERE t.supervisor_id = @supervisor_id;
GO

-- 4.4  Partner professors sharing research interests with an academic
CREATE OR ALTER FUNCTION dbo.FindPartnerCollaborators (@academic_id INT)
RETURNS TABLE
AS
RETURN
    SELECT pp.person_id AS partner_prof_id, p.full_name AS partner_professor,
           pu.name AS partner_university, COUNT(*) AS shared_research_areas
    FROM AcademicResearchInterest ai
    JOIN PartnerResearchInterest pri ON pri.area_id = ai.area_id
    JOIN PartnerProfessor pp  ON pp.person_id = pri.partner_prof_id
    JOIN Person p             ON p.person_id = pp.person_id
    JOIN PartnerDepartment pd ON pd.pdept_id = pp.pdept_id
    JOIN PartnerUniversity pu ON pu.uni_id = pd.partner_uni_id
    WHERE ai.academic_id = @academic_id
    GROUP BY pp.person_id, p.full_name, pu.name;
GO

-- 4.5  Partner professors ranked by research areas shared with a thesis topic
CREATE OR ALTER FUNCTION dbo.FindCoSupervisors (@opp_id INT)
RETURNS TABLE
AS
RETURN
    SELECT x.partner_prof_id, x.partner_professor, x.partner_university, x.shared_areas,
           RANK() OVER (ORDER BY x.shared_areas DESC) AS ranking
    FROM (
        SELECT pp.person_id AS partner_prof_id, p.full_name AS partner_professor,
               pu.name AS partner_university, COUNT(*) AS shared_areas
        FROM ThesisArea ta
        JOIN PartnerResearchInterest pri ON pri.area_id = ta.area_id
        JOIN PartnerProfessor pp  ON pp.person_id = pri.partner_prof_id
        JOIN Person p             ON p.person_id = pp.person_id
        JOIN PartnerDepartment pd ON pd.pdept_id = pp.pdept_id
        JOIN PartnerUniversity pu ON pu.uni_id = pd.partner_uni_id
        WHERE ta.opp_id = @opp_id
        GROUP BY pp.person_id, p.full_name, pu.name
    ) AS x;
GO

-- 4.6  Applicants of a thesis topic
CREATE OR ALTER FUNCTION dbo.ViewTopicApplicants (@opp_id INT)
RETURNS TABLE
AS
RETURN
    SELECT a.app_id, p.full_name AS applicant, pr.name AS program, s.gpa, s.language_level,
           a.status AS application_status,
           (SELECT COUNT(*) FROM OpportunityRequiredSkill rs
              JOIN StudentSkill ss ON ss.skill_id = rs.skill_id AND ss.student_id = a.student_id
             WHERE rs.opp_id = a.opp_id) AS required_skills_held
    FROM Application a
    JOIN ThesisTopic t ON t.opp_id = a.opp_id
    JOIN Student s     ON s.person_id = a.student_id
    JOIN Person p      ON p.person_id = a.student_id
    JOIN Program pr    ON pr.program_id = s.program_id
    WHERE a.opp_id = @opp_id;
GO

-- 4.15  Outputs of a research project (caller orders by output_date)
CREATE OR ALTER FUNCTION dbo.ViewProjectOutputs (@project_id INT)
RETURNS TABLE
AS
RETURN
    SELECT output_id, type, title, output_date, reference, status
    FROM ResearchOutput
    WHERE project_id = @project_id;
GO

-- 4.16  Upcoming deadlines of the projects an academic takes part in
CREATE OR ALTER FUNCTION dbo.GetMyProjectDeadlines (@academic_id INT, @days_ahead INT)
RETURNS TABLE
AS
RETURN
    SELECT rp.project_id, rp.title AS project, d.deadline,
           DATEDIFF(DAY, CAST(GETDATE() AS DATE), d.deadline) AS days_remaining
    FROM ResearchProject rp
    JOIN ProjectDeadline d ON d.project_id = rp.project_id
    WHERE (rp.pi_id = @academic_id
           OR EXISTS (SELECT 1 FROM ProjectGIUParticipant gp
                      WHERE gp.project_id = rp.project_id AND gp.academic_id = @academic_id))
      AND d.deadline BETWEEN CAST(GETDATE() AS DATE) AND DATEADD(DAY, @days_ahead, CAST(GETDATE() AS DATE));
GO

-- 4.17  Professor visits coordinated by an academic
CREATE OR ALTER FUNCTION dbo.ViewMyCoordinatedVisits (@coordinator_id INT)
RETURNS TABLE
AS
RETURN
    SELECT v.visit_id, p.full_name AS visiting_professor, pu.name AS university, f.name AS host_faculty,
           v.start_date, v.end_date, v.status,
           (SELECT COUNT(*) FROM AgendaItem ai WHERE ai.visit_id = v.visit_id) AS agenda_items
    FROM ProfessorVisit v
    JOIN Person p             ON p.person_id = v.partner_prof_id
    JOIN PartnerProfessor pp  ON pp.person_id = v.partner_prof_id
    JOIN PartnerDepartment pd ON pd.pdept_id = pp.pdept_id
    JOIN PartnerUniversity pu ON pu.uni_id = pd.partner_uni_id
    JOIN Faculty f            ON f.faculty_id = v.host_faculty_id
    WHERE v.coordinator_id = @coordinator_id;
GO

------------------------------- Section 5: Partner Professor --------------------

-- 5.2  GIU academics sharing research interests with a partner professor
CREATE OR ALTER FUNCTION dbo.FindGIUCollaborators (@partner_prof_id INT)
RETURNS TABLE
AS
RETURN
    SELECT g.person_id AS academic_id, p.full_name AS giu_academic, d.name AS department,
           COUNT(*) AS shared_research_areas
    FROM PartnerResearchInterest pri
    JOIN AcademicResearchInterest ai ON ai.area_id = pri.area_id
    JOIN GIUAcademic g ON g.person_id = ai.academic_id
    JOIN Person p      ON p.person_id = g.person_id
    JOIN Department d  ON d.dept_id = g.dept_id
    WHERE pri.partner_prof_id = @partner_prof_id
    GROUP BY g.person_id, p.full_name, d.name;
GO

-- 5.4  Thesis topics co-supervised by a partner professor and their accepted students
CREATE OR ALTER FUNCTION dbo.ViewCoSupervisedTopics (@co_supervisor_id INT)
RETURNS TABLE
AS
RETURN
    SELECT o.opp_id, o.title AS topic, o.status, sup.full_name AS giu_supervisor,
           (SELECT STRING_AGG(sp.full_name, ', ')
              FROM Application a JOIN Person sp ON sp.person_id = a.student_id
             WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') AS accepted_students
    FROM ThesisTopic t
    JOIN Opportunity o ON o.opp_id = t.opp_id
    JOIN Person sup    ON sup.person_id = t.supervisor_id
    WHERE t.co_supervisor_id = @co_supervisor_id;
GO

-- 5.6  Agenda of a visit (caller orders by seq_no)
CREATE OR ALTER FUNCTION dbo.ViewVisitAgenda (@visit_id INT)
RETURNS TABLE
AS
RETURN
    SELECT seq_no, activity_type, title, date_time, location, audience
    FROM AgendaItem
    WHERE visit_id = @visit_id;
GO

-- 5.8  Research projects a partner professor takes part in
CREATE OR ALTER FUNCTION dbo.ViewMyResearchProjects (@partner_prof_id INT)
RETURNS TABLE
AS
RETURN
    SELECT rp.project_id, rp.title AS project, ppp.role AS my_role, rp.status,
           pi.full_name AS principal_investigator, rp.start_date, rp.end_date,
           (SELECT STRING_AGG(ra.name, ', ')
              FROM ProjectArea pa JOIN ResearchArea ra ON ra.area_id = pa.area_id
             WHERE pa.project_id = rp.project_id) AS research_areas,
           (SELECT COUNT(*) FROM ResearchOutput ro WHERE ro.project_id = rp.project_id) AS outputs
    FROM ProjectPartnerParticipant ppp
    JOIN ResearchProject rp ON rp.project_id = ppp.project_id
    JOIN Person pi          ON pi.person_id = rp.pi_id
    WHERE ppp.partner_prof_id = @partner_prof_id;
GO

-- 5.9  Programs offered by the partner professor's university and their fields
CREATE OR ALTER FUNCTION dbo.ViewMyUniversityPrograms (@partner_prof_id INT)
RETURNS TABLE
AS
RETURN
    SELECT pd.name AS department, prg.name AS program, prg.degree_level,
           (SELECT STRING_AGG(f.name, ', ')
              FROM PartnerProgramField ppf JOIN Field f ON f.field_id = ppf.field_id
             WHERE ppf.pprog_id = prg.pprog_id) AS fields
    FROM PartnerProfessor me
    JOIN PartnerDepartment myd ON myd.pdept_id = me.pdept_id
    JOIN PartnerDepartment pd  ON pd.partner_uni_id = myd.partner_uni_id
    JOIN PartnerProgram prg    ON prg.pdept_id = pd.pdept_id
    WHERE me.person_id = @partner_prof_id;
GO

------------------------------- Section 6: Company Representative ---------------

-- 6.3  Placements offered by a representative and how many seats are filled
CREATE OR ALTER FUNCTION dbo.ViewMyPlacements (@offered_by_rep_id INT)
RETURNS TABLE
AS
RETURN
    SELECT o.opp_id, o.title AS opportunity, o.status, o.capacity,
           (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id) AS applications,
           (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') AS accepted_students
    FROM IndustryPlacement ip
    JOIN Opportunity o ON o.opp_id = ip.opp_id
    WHERE ip.offered_by_rep_id = @offered_by_rep_id;
GO

-- 6.4  Applicants of one of the representative's placements (empty if not theirs)
CREATE OR ALTER FUNCTION dbo.ViewPlacementApplicants (@opp_id INT, @offered_by_rep_id INT)
RETURNS TABLE
AS
RETURN
    SELECT a.app_id, p.full_name AS applicant, pr.name AS program, s.gpa,
           (SELECT STRING_AGG(sk.name, ', ')
              FROM StudentSkill ss JOIN Skill sk ON sk.skill_id = ss.skill_id
             WHERE ss.student_id = a.student_id) AS skills,
           dbo.GetSkillMatch(a.student_id, a.opp_id) AS skill_match_percentage,
           a.status AS application_status
    FROM IndustryPlacement ip
    JOIN Application a ON a.opp_id = ip.opp_id
    JOIN Student s     ON s.person_id = a.student_id
    JOIN Person p      ON p.person_id = a.student_id
    JOIN Program pr    ON pr.program_id = s.program_id
    WHERE ip.opp_id = @opp_id AND ip.offered_by_rep_id = @offered_by_rep_id;
GO

------------------------------- Section 7: Topic Provider -----------------------

-- 7.4  Thesis topics submitted by a provider
CREATE OR ALTER FUNCTION dbo.ViewMySubmittedTopics (@provider_id INT)
RETURNS TABLE
AS
RETURN
    SELECT o.opp_id, o.title AS topic, o.status, sup.full_name AS supervisor, cs.full_name AS co_supervisor,
           (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id) AS applications,
           (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') AS accepted_students
    FROM ThesisTopic t
    JOIN Opportunity o  ON o.opp_id = t.opp_id
    JOIN Person sup     ON sup.person_id = t.supervisor_id
    LEFT JOIN Person cs ON cs.person_id = t.co_supervisor_id
    WHERE t.provider_id = @provider_id;
GO

-- 7.5  Thesis topics (not cancelled) that still have no partner co-supervisor
CREATE OR ALTER FUNCTION dbo.ViewTopicsWithoutCoSupervisor ()
RETURNS TABLE
AS
RETURN
    SELECT o.opp_id, o.title AS topic, prov.full_name AS provider, sup.full_name AS supervisor,
           (SELECT STRING_AGG(ra.name, ', ')
              FROM ThesisArea ta JOIN ResearchArea ra ON ra.area_id = ta.area_id
             WHERE ta.opp_id = t.opp_id) AS research_areas
    FROM ThesisTopic t
    JOIN Opportunity o ON o.opp_id = t.opp_id
    JOIN Person prov   ON prov.person_id = t.provider_id
    JOIN Person sup    ON sup.person_id = t.supervisor_id
    WHERE t.co_supervisor_id IS NULL AND o.status <> 'Cancelled';
GO

------------------------------- Section 8: Student ------------------------------

-- 8.1  A student's profile with program, department and faculty
CREATE OR ALTER FUNCTION dbo.ViewMyProfile (@person_id INT)
RETURNS TABLE
AS
RETURN
    SELECT p.person_id, p.full_name, p.email, p.phone, p.account_status,
           s.student_no, s.current_semester, s.gpa, s.language_level, s.cv,
           pr.program_id, pr.name AS program, pr.degree_level,
           d.name AS department, f.name AS faculty
    FROM Student s
    JOIN Person p     ON p.person_id = s.person_id
    JOIN Program pr   ON pr.program_id = s.program_id
    JOIN Department d ON d.dept_id = pr.dept_id
    JOIN Faculty f    ON f.faculty_id = d.faculty_id
    WHERE s.person_id = @person_id;
GO

-- 8.2  Academic fields of the student's program
CREATE OR ALTER FUNCTION dbo.ViewMyFields (@person_id INT)
RETURNS TABLE
AS
RETURN
    SELECT f.field_id, f.name AS field, f.description
    FROM Student s
    JOIN ProgramField pf ON pf.program_id = s.program_id
    JOIN Field f         ON f.field_id = pf.field_id
    WHERE s.person_id = @person_id;
GO

-- 8.7  Open opportunities of a given type (NULL, '' or 'All' = every type).
--      "Open" = status Open and today is between the opening and closing dates.
CREATE OR ALTER FUNCTION dbo.BrowseOpenOpportunities (@type VARCHAR(30))
RETURNS TABLE
AS
RETURN
    SELECT o.opp_id, o.title AS opportunity, ISNULL(o.opp_type, 'General') AS type,
           o.location_mode, o.app_close_date AS closing_date,
           dbo.GetRemainingCapacity(o.opp_id) AS remaining_seats
    FROM Opportunity o
    WHERE o.status = 'Open'
      AND CAST(GETDATE() AS DATE) BETWEEN o.app_open_date AND o.app_close_date
      AND (@type IS NULL OR @type IN ('', 'All') OR o.opp_type = @type);
GO

-- 8.8  Full details of an opportunity in one row (subtype details and requirement lists)
CREATE OR ALTER FUNCTION dbo.ViewOpportunityDetails (@opp_id INT)
RETURNS TABLE
AS
RETURN
    SELECT o.opp_id, o.title, o.description, ISNULL(o.opp_type, 'General') AS type, o.status,
           o.app_open_date, o.app_close_date, o.capacity,
           dbo.GetRemainingCapacity(o.opp_id) AS remaining_seats,
           o.location_mode, a.title AS agreement,
           -- short program / mobility program
           COALESCE(sp.duration, mp.duration) AS duration,
           sp.location, sp.hosting_arrangements,
           mp.mobility_type,
           CASE WHEN mp.opp_id IS NOT NULL THEN ISNULL(sendu.name, 'GIU') END AS sending_university,
           CASE WHEN sp.opp_id IS NOT NULL OR mp.opp_id IS NOT NULL
                THEN COALESCE(sphost.name, mphost.name, 'GIU') END AS host_university,
           -- thesis topic
           prov.full_name AS topic_provider, sup.full_name AS supervisor, cosup.full_name AS co_supervisor,
           t.expected_outcomes, t.funding_info, t.travel_info, t.accommodation_info,
           -- industry placement
           cr.company_name AS company, rep.full_name AS offered_by,
           -- requirement lists
           (SELECT STRING_AGG(f.name, ', ') FROM OpportunityField x JOIN Field f ON f.field_id = x.field_id
             WHERE x.opp_id = o.opp_id) AS fields,
           (SELECT STRING_AGG(pr.name, ', ') FROM OpportunityEligibleProgram x JOIN Program pr ON pr.program_id = x.program_id
             WHERE x.opp_id = o.opp_id) AS eligible_programs,
           (SELECT STRING_AGG(CONCAT(c.code, ' ', c.title), ', ') FROM OpportunityPrerequisite x JOIN Course c ON c.course_id = x.course_id
             WHERE x.opp_id = o.opp_id) AS prerequisite_courses,
           (SELECT STRING_AGG(sk.name, ', ') FROM OpportunityRequiredSkill x JOIN Skill sk ON sk.skill_id = x.skill_id
             WHERE x.opp_id = o.opp_id) AS required_skills,
           (SELECT STRING_AGG(x.language_req, ', ') FROM OpportunityLanguageRequirement x
             WHERE x.opp_id = o.opp_id) AS language_requirements,
           (SELECT STRING_AGG(CONVERT(VARCHAR(10), x.relevant_date, 23), ', ') FROM OpportunityRelevantDate x
             WHERE x.opp_id = o.opp_id) AS relevant_dates,
           (SELECT STRING_AGG(ra.name, ', ') FROM ThesisArea x JOIN ResearchArea ra ON ra.area_id = x.area_id
             WHERE x.opp_id = o.opp_id) AS research_areas
    FROM Opportunity o
    LEFT JOIN CooperationAgreement a     ON a.agreement_id = o.agreement_id
    LEFT JOIN ShortProgram sp            ON sp.opp_id = o.opp_id
    LEFT JOIN PartnerUniversity sphost   ON sphost.uni_id = sp.host_uni_id
    LEFT JOIN MobilityProgram mp         ON mp.opp_id = o.opp_id
    LEFT JOIN PartnerUniversity sendu    ON sendu.uni_id = mp.sending_uni_id
    LEFT JOIN PartnerUniversity mphost   ON mphost.uni_id = mp.host_uni_id
    LEFT JOIN ThesisTopic t              ON t.opp_id = o.opp_id
    LEFT JOIN Person prov                ON prov.person_id = t.provider_id
    LEFT JOIN Person sup                 ON sup.person_id = t.supervisor_id
    LEFT JOIN Person cosup               ON cosup.person_id = t.co_supervisor_id
    LEFT JOIN IndustryPlacement ip       ON ip.opp_id = o.opp_id
    LEFT JOIN CompanyRepresentative cr   ON cr.person_id = ip.offered_by_rep_id
    LEFT JOIN Person rep                 ON rep.person_id = ip.offered_by_rep_id
    WHERE o.opp_id = @opp_id;
GO

-- 8.9  Open opportunities whose program, prerequisite and skill requirements the student meets
CREATE OR ALTER FUNCTION dbo.ViewEligibleOpportunities (@student_id INT)
RETURNS TABLE
AS
RETURN
    SELECT o.opp_id, o.title AS opportunity, ISNULL(o.opp_type, 'General') AS type,
           o.location_mode, o.app_close_date AS closing_date,
           dbo.GetRemainingCapacity(o.opp_id) AS remaining_seats,
           CASE WHEN EXISTS (SELECT 1 FROM Application a
                             WHERE a.opp_id = o.opp_id AND a.student_id = @student_id)
                THEN 1 ELSE 0 END AS already_applied
    FROM Opportunity o
    WHERE o.status = 'Open'
      AND CAST(GETDATE() AS DATE) BETWEEN o.app_open_date AND o.app_close_date
      AND dbo.CheckEligibility(@student_id, o.opp_id) = 1;
GO

-- 8.10  Requirements of an opportunity that the student is still missing
--       (a 'Program' row is added when the student's program is not eligible)
CREATE OR ALTER FUNCTION dbo.ViewMissingRequirements (@student_id INT, @opp_id INT)
RETURNS TABLE
AS
RETURN
    SELECT 'Program' AS requirement_type,
           CONCAT('Open only to: ', (SELECT STRING_AGG(pr.name, ', ')
                                       FROM OpportunityEligibleProgram x JOIN Program pr ON pr.program_id = x.program_id
                                      WHERE x.opp_id = @opp_id)) AS missing_requirement
    FROM Student s
    WHERE s.person_id = @student_id
      AND EXISTS (SELECT 1 FROM OpportunityEligibleProgram WHERE opp_id = @opp_id)
      AND NOT EXISTS (SELECT 1 FROM OpportunityEligibleProgram
                      WHERE opp_id = @opp_id AND program_id = s.program_id)
    UNION ALL
    SELECT 'Course', CONCAT(c.code, ' ', c.title)
    FROM OpportunityPrerequisite op
    JOIN Course c ON c.course_id = op.course_id
    WHERE op.opp_id = @opp_id
      AND NOT EXISTS (SELECT 1 FROM StudentCompletedCourse sc
                      WHERE sc.student_id = @student_id AND sc.course_id = op.course_id)
    UNION ALL
    SELECT 'Skill', sk.name
    FROM OpportunityRequiredSkill rs
    JOIN Skill sk ON sk.skill_id = rs.skill_id
    WHERE rs.opp_id = @opp_id
      AND NOT EXISTS (SELECT 1 FROM StudentSkill ss
                      WHERE ss.student_id = @student_id AND ss.skill_id = rs.skill_id);
GO

-- 8.11  Open thesis topics ranked by how many of the student's fields and skills they match
CREATE OR ALTER FUNCTION dbo.RecommendThesisTopics (@student_id INT)
RETURNS TABLE
AS
RETURN
    SELECT x.opp_id, x.topic, x.supervisor, x.closing_date, x.field_matches, x.skill_matches,
           x.field_matches + x.skill_matches AS match_score,
           RANK() OVER (ORDER BY x.field_matches + x.skill_matches DESC) AS recommendation_rank
    FROM (
        SELECT o.opp_id, o.title AS topic, sup.full_name AS supervisor, o.app_close_date AS closing_date,
               -- fields of the topic (its research areas' fields + its own fields) that belong to my program
               (SELECT COUNT(*) FROM (
                    SELECT ra.field_id FROM ThesisArea ta JOIN ResearchArea ra ON ra.area_id = ta.area_id
                     WHERE ta.opp_id = o.opp_id
                    UNION
                    SELECT ofl.field_id FROM OpportunityField ofl WHERE ofl.opp_id = o.opp_id
                ) AS tf
                WHERE tf.field_id IN (SELECT pf.field_id FROM ProgramField pf
                                        JOIN Student s ON s.program_id = pf.program_id
                                       WHERE s.person_id = @student_id)) AS field_matches,
               -- required skills of the topic that I have
               (SELECT COUNT(*) FROM OpportunityRequiredSkill rs
                  JOIN StudentSkill ss ON ss.skill_id = rs.skill_id AND ss.student_id = @student_id
                 WHERE rs.opp_id = o.opp_id) AS skill_matches
        FROM ThesisTopic t
        JOIN Opportunity o ON o.opp_id = t.opp_id
        JOIN Person sup    ON sup.person_id = t.supervisor_id
        WHERE o.status = 'Open'
          AND CAST(GETDATE() AS DATE) BETWEEN o.app_open_date AND o.app_close_date
    ) AS x;
GO

-- 8.15  All applications of a student with their status and next interview
CREATE OR ALTER FUNCTION dbo.ViewMyApplications (@student_id INT)
RETURNS TABLE
AS
RETURN
    SELECT a.app_id, o.opp_id, o.title AS opportunity, ISNULL(o.opp_type, 'General') AS type,
           a.app_date AS application_date, a.status, a.decision_date,
           (SELECT MIN(i.interview_date) FROM Interview i
             WHERE i.app_id = a.app_id AND i.interview_date >= CAST(GETDATE() AS DATE)) AS next_interview
    FROM Application a
    JOIN Opportunity o ON o.opp_id = a.opp_id
    WHERE a.student_id = @student_id;
GO

-- 8.16  A student's interviews; the timing column tells upcoming from past ones
CREATE OR ALTER FUNCTION dbo.ViewMyInterviews (@student_id INT)
RETURNS TABLE
AS
RETURN
    SELECT i.interview_id, o.title AS opportunity, i.interview_date, i.interview_time,
           i.location_mode AS mode, i.outcome,
           CASE WHEN i.interview_date >= CAST(GETDATE() AS DATE) THEN 'Upcoming' ELSE 'Past' END AS timing
    FROM Interview i
    JOIN Application a ON a.app_id = i.app_id
    JOIN Opportunity o ON o.opp_id = a.opp_id
    WHERE a.student_id = @student_id;
GO

-- 8.18  Participations of a student in short programs and mobilities
CREATE OR ALTER FUNCTION dbo.ViewMyParticipations (@student_id INT)
RETURNS TABLE
AS
RETURN
    SELECT pa.part_id, o.title AS opportunity, pa.part_type AS participation_type,
           pa.start_date, pa.end_date,
           CASE WHEN pa.part_type = 'Mobility'
                THEN CONCAT('Pre-travel: ', sm.pre_travel_status, ' | During: ', sm.during_status,
                            ' | Post: ', sm.post_status,
                            CASE WHEN sm.final_outcome IS NOT NULL THEN ' | Outcome: ' + sm.final_outcome ELSE '' END)
                ELSE CONCAT('Payment: ', pp.payment_status, ' | Visa: ', pp.visa_status,
                            ' | Travel: ', pp.travel_status)
           END AS current_status
    FROM Participation pa
    JOIN Application a ON a.app_id = pa.app_id
    JOIN Opportunity o ON o.opp_id = a.opp_id
    LEFT JOIN StudentMobility sm      ON sm.part_id = pa.part_id
    LEFT JOIN ProgramParticipation pp ON pp.part_id = pa.part_id
    WHERE a.student_id = @student_id;
GO

-- 8.19  Course equivalencies of a student's mobilities
CREATE OR ALTER FUNCTION dbo.ViewMyCourseEquivalencies (@student_id INT)
RETURNS TABLE
AS
RETURN
    SELECT ce.part_id, o.title AS mobility, ce.host_course_title AS host_course, ce.host_credits,
           CONCAT(c.code, ' ', c.title) AS giu_course, ce.transferred_credits, ce.approval_status
    FROM CourseEquivalency ce
    JOIN Participation pa ON pa.part_id = ce.part_id
    JOIN Application a    ON a.app_id = pa.app_id
    JOIN Opportunity o    ON o.opp_id = a.opp_id
    JOIN Course c         ON c.course_id = ce.giu_course_id
    WHERE a.student_id = @student_id;
GO

-- 8.20  Open funding opportunities of a given type (NULL, '' or 'All' = every type)
CREATE OR ALTER FUNCTION dbo.BrowseFunding (@type VARCHAR(30))
RETURNS TABLE
AS
RETURN
    SELECT fund_id, title, type, provider, amount, deadline, description
    FROM FundingOpportunity
    WHERE status = 'Open'
      AND deadline >= CAST(GETDATE() AS DATE)
      AND (@type IS NULL OR @type IN ('', 'All') OR type = @type);
GO

------------------------------- Section 9: Any portal user ----------------------

-- 9.1  Notifications of a person, optionally only unread ones (caller orders by created_at)
CREATE OR ALTER FUNCTION dbo.ViewMyNotifications (@recipient_id INT, @unread_only BIT)
RETURNS TABLE
AS
RETURN
    SELECT notif_id, message, category, urgency, created_at, is_read, read_at
    FROM Notification
    WHERE recipient_id = @recipient_id
      AND (ISNULL(@unread_only, 0) = 0 OR is_read = 0);
GO

/* ============================================================================
   PART 6 - STORED PROCEDURES
   Pattern used by every procedure:
     1. validate the input and the business rules -> THROW with a clear message
        that says what is wrong and how to fix it
     2. do the change (inside a transaction when several tables are written)
     3. SELECT a confirmation row:  Message, NewId
   ============================================================================ */

------------------------------- Notification helpers (used by other procedures) --

-- 1.23  Send a notification to a person
CREATE OR ALTER PROCEDURE dbo.SendNotification
    @recipient_id INT,
    @message      VARCHAR(500),
    @category     VARCHAR(30),
    @urgency      VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET @category = ISNULL(NULLIF(@category, ''), 'General');
    SET @urgency  = ISNULL(NULLIF(@urgency, ''), 'Normal');

    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @recipient_id)
        THROW 50003, 'The recipient does not exist. Choose a person from the list.', 1;
    IF NULLIF(LTRIM(RTRIM(@message)), '') IS NULL
        THROW 50001, 'The notification message is empty. Write the message you want to send.', 1;
    IF @category NOT IN ('General', 'Application', 'Interview', 'Visit', 'Agreement', 'Deadline', 'Research', 'Account')
        THROW 50001, 'Invalid category. Use General, Application, Interview, Visit, Agreement, Deadline, Research or Account.', 1;
    IF @urgency NOT IN ('Low', 'Normal', 'High', 'Urgent')
        THROW 50001, 'Invalid urgency. Use Low, Normal, High or Urgent.', 1;

    INSERT INTO Notification (recipient_id, message, category, urgency)
    VALUES (@recipient_id, @message, @category, @urgency);

    SELECT CONCAT('Notification sent to ', (SELECT full_name FROM Person WHERE person_id = @recipient_id), '.') AS Message,
           CAST(SCOPE_IDENTITY() AS INT) AS NewId;
END;
GO

-- 8.21  Notify a student that the status of their application changed
CREATE OR ALTER PROCEDURE dbo.NotifyApplicationStatus
    @app_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @student_id INT, @status VARCHAR(20), @title VARCHAR(200), @msg VARCHAR(500);

    SELECT @student_id = a.student_id, @status = a.status, @title = o.title
    FROM Application a JOIN Opportunity o ON o.opp_id = a.opp_id
    WHERE a.app_id = @app_id;

    IF @student_id IS NULL
        THROW 50003, 'Application not found. Choose an existing application.', 1;

    SET @msg = CONCAT('The status of your application #', @app_id, ' to "', @title, '" is now: ', @status, '.');

    INSERT INTO Notification (recipient_id, message, category, urgency)
    VALUES (@student_id, @msg, 'Application', CASE WHEN @status IN ('Accepted', 'Rejected') THEN 'High' ELSE 'Normal' END);

    SELECT @msg AS Message, CAST(SCOPE_IDENTITY() AS INT) AS NewId;
END;
GO

/* ---------------------------------------------------------------------------
   SECTION 1 - SYSTEM ADMIN
   --------------------------------------------------------------------------- */

-- 1.2  Add a new student (Person + Student in one transaction)
CREATE OR ALTER PROCEDURE dbo.AddStudent
    @full_name        VARCHAR(150),
    @email            VARCHAR(150),
    @phone            VARCHAR(30),
    @student_no       VARCHAR(20),
    @current_semester INT,
    @gpa              DECIMAL(3,2),
    @language_level   VARCHAR(30),
    @cv               VARCHAR(300),
    @program_id       INT,
    @person_id        INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@full_name)), '') IS NULL
        THROW 50001, 'Full name is required. Enter the student''s full name.', 1;
    IF @email IS NULL OR @email NOT LIKE '%_@_%._%'
        THROW 50001, 'The email address is not valid. Enter an address such as name@example.com.', 1;
    IF EXISTS (SELECT 1 FROM Person WHERE email = @email)
        THROW 50002, 'This email is already used by another account. Use a different email address.', 1;
    IF NULLIF(LTRIM(RTRIM(@student_no)), '') IS NULL
        THROW 50001, 'Student number is required. Enter the student''s application/student number.', 1;
    IF EXISTS (SELECT 1 FROM Student WHERE student_no = @student_no)
        THROW 50002, 'This student number is already registered. Check the number and try again.', 1;
    IF @current_semester IS NULL OR @current_semester NOT BETWEEN 1 AND 14
        THROW 50001, 'Current semester must be between 1 and 14.', 1;
    IF @gpa IS NOT NULL AND @gpa NOT BETWEEN 0.70 AND 5.00
        THROW 50001, 'GPA must be between 0.70 and 5.00 (German grading scale).', 1;
    IF @language_level IS NOT NULL AND @language_level NOT IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2', 'Native')
        THROW 50001, 'Language level must be one of A1, A2, B1, B2, C1, C2 or Native.', 1;
    IF NOT EXISTS (SELECT 1 FROM Program WHERE program_id = @program_id)
        THROW 50003, 'The selected program does not exist. Choose a program from the list.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Person (full_name, email, phone) VALUES (@full_name, @email, @phone);
        SET @person_id = SCOPE_IDENTITY();
        INSERT INTO Student (person_id, student_no, current_semester, gpa, language_level, cv, program_id)
        VALUES (@person_id, @student_no, @current_semester, @gpa, @language_level, @cv, @program_id);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('Student "', @full_name, '" was added with ID ', @person_id, '.') AS Message, @person_id AS NewId;
END;
GO

-- 1.3  Add a new GIU academic
CREATE OR ALTER PROCEDURE dbo.AddGIUAcademic
    @full_name     VARCHAR(150),
    @email         VARCHAR(150),
    @phone         VARCHAR(30),
    @academic_rank VARCHAR(50),
    @dept_id       INT,
    @person_id     INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@full_name)), '') IS NULL
        THROW 50001, 'Full name is required. Enter the academic''s full name.', 1;
    IF @email IS NULL OR @email NOT LIKE '%_@_%._%'
        THROW 50001, 'The email address is not valid. Enter an address such as name@example.com.', 1;
    IF EXISTS (SELECT 1 FROM Person WHERE email = @email)
        THROW 50002, 'This email is already used by another account. Use a different email address.', 1;
    IF NULLIF(LTRIM(RTRIM(@academic_rank)), '') IS NULL
        THROW 50001, 'Academic rank is required (for example Professor or Lecturer).', 1;
    IF NOT EXISTS (SELECT 1 FROM Department WHERE dept_id = @dept_id)
        THROW 50003, 'The selected department does not exist. Choose a department from the list.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Person (full_name, email, phone) VALUES (@full_name, @email, @phone);
        SET @person_id = SCOPE_IDENTITY();
        INSERT INTO GIUAcademic (person_id, academic_rank, dept_id) VALUES (@person_id, @academic_rank, @dept_id);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('GIU academic "', @full_name, '" was added with ID ', @person_id, '.') AS Message, @person_id AS NewId;
END;
GO

-- 1.4  Add a new partner professor
CREATE OR ALTER PROCEDURE dbo.AddPartnerProfessor
    @full_name VARCHAR(150),
    @email     VARCHAR(150),
    @phone     VARCHAR(30),
    @title     VARCHAR(50),
    @pdept_id  INT,
    @person_id INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@full_name)), '') IS NULL
        THROW 50001, 'Full name is required. Enter the professor''s full name.', 1;
    IF @email IS NULL OR @email NOT LIKE '%_@_%._%'
        THROW 50001, 'The email address is not valid. Enter an address such as name@example.com.', 1;
    IF EXISTS (SELECT 1 FROM Person WHERE email = @email)
        THROW 50002, 'This email is already used by another account. Use a different email address.', 1;
    IF NOT EXISTS (SELECT 1 FROM PartnerDepartment WHERE pdept_id = @pdept_id)
        THROW 50003, 'The selected partner department does not exist. Choose a department from the list.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Person (full_name, email, phone) VALUES (@full_name, @email, @phone);
        SET @person_id = SCOPE_IDENTITY();
        INSERT INTO PartnerProfessor (person_id, title, pdept_id) VALUES (@person_id, @title, @pdept_id);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('Partner professor "', @full_name, '" was added with ID ', @person_id, '.') AS Message, @person_id AS NewId;
END;
GO

-- 1.5  Add a new company representative
CREATE OR ALTER PROCEDURE dbo.AddCompanyRep
    @full_name    VARCHAR(150),
    @email        VARCHAR(150),
    @phone        VARCHAR(30),
    @company_name VARCHAR(150),
    @sector       VARCHAR(100),
    @position     VARCHAR(100),
    @location     VARCHAR(100),
    @person_id    INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@full_name)), '') IS NULL
        THROW 50001, 'Full name is required. Enter the representative''s full name.', 1;
    IF @email IS NULL OR @email NOT LIKE '%_@_%._%'
        THROW 50001, 'The email address is not valid. Enter an address such as name@example.com.', 1;
    IF EXISTS (SELECT 1 FROM Person WHERE email = @email)
        THROW 50002, 'This email is already used by another account. Use a different email address.', 1;
    IF NULLIF(LTRIM(RTRIM(@company_name)), '') IS NULL
        THROW 50001, 'Company name is required.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Person (full_name, email, phone) VALUES (@full_name, @email, @phone);
        SET @person_id = SCOPE_IDENTITY();
        INSERT INTO CompanyRepresentative (person_id, company_name, sector, position, location)
        VALUES (@person_id, @company_name, @sector, @position, @location);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('Company representative "', @full_name, '" was added with ID ', @person_id, '.') AS Message, @person_id AS NewId;
END;
GO

-- 1.6  Update a person's contact details
CREATE OR ALTER PROCEDURE dbo.UpdatePersonContact
    @person_id INT,
    @email     VARCHAR(150),
    @phone     VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @person_id)
        THROW 50003, 'Person not found. Choose a person from the list.', 1;
    IF @email IS NULL OR @email NOT LIKE '%_@_%._%'
        THROW 50001, 'The email address is not valid. Enter an address such as name@example.com.', 1;
    IF EXISTS (SELECT 1 FROM Person WHERE email = @email AND person_id <> @person_id)
        THROW 50002, 'This email is already used by another account. Use a different email address.', 1;

    UPDATE Person SET email = @email, phone = @phone WHERE person_id = @person_id;
    SELECT 'Contact details updated.' AS Message, @person_id AS NewId;
END;
GO

-- 1.7  Activate, deactivate or suspend an account
CREATE OR ALTER PROCEDURE dbo.UpdateAccountStatus
    @person_id      INT,
    @account_status VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @old VARCHAR(20), @name VARCHAR(150);
    SELECT @old = account_status, @name = full_name FROM Person WHERE person_id = @person_id;

    IF @old IS NULL
        THROW 50003, 'Person not found. Choose a person from the list.', 1;
    IF @account_status NOT IN ('Active', 'Deactivated', 'Suspended') OR @account_status IS NULL
        THROW 50001, 'Invalid account status. Use Active, Deactivated or Suspended.', 1;
    IF @old = @account_status
    BEGIN
        DECLARE @same NVARCHAR(400) = CONCAT('The account of ', @name, ' is already ', @old, '. Choose a different status.');
        THROW 50004, @same, 1;
    END;

    UPDATE Person SET account_status = @account_status WHERE person_id = @person_id;

    INSERT INTO Notification (recipient_id, message, category, urgency)
    VALUES (@person_id, CONCAT('Your account status changed from ', @old, ' to ', @account_status, '.'), 'Account', 'High');

    SELECT CONCAT('The account of ', @name, ' is now ', @account_status, '.') AS Message, @person_id AS NewId;
END;
GO

-- 1.8  Allow a GIU academic, partner professor or company representative to submit thesis topics
CREATE OR ALTER PROCEDURE dbo.RegisterTopicProvider
    @person_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @person_id)
        THROW 50003, 'Person not found. Choose a person from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM GIUAcademic WHERE person_id = @person_id)
       AND NOT EXISTS (SELECT 1 FROM PartnerProfessor WHERE person_id = @person_id)
       AND NOT EXISTS (SELECT 1 FROM CompanyRepresentative WHERE person_id = @person_id)
        THROW 50004, 'Only GIU academics, partner professors and company representatives can become topic providers.', 1;
    IF EXISTS (SELECT 1 FROM TopicProvider WHERE person_id = @person_id)
        THROW 50002, 'This person is already a topic provider.', 1;

    INSERT INTO TopicProvider (person_id) VALUES (@person_id);
    SELECT CONCAT((SELECT full_name FROM Person WHERE person_id = @person_id), ' can now submit thesis topics.') AS Message,
           @person_id AS NewId;
END;
GO

-- 1.9  Register a GIU academic, partner professor or company representative as an interviewer
CREATE OR ALTER PROCEDURE dbo.RegisterInterviewer
    @person_id      INT,
    @role           VARCHAR(100),
    @interviewer_id INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @person_id)
        THROW 50003, 'Person not found. Choose a person from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM GIUAcademic WHERE person_id = @person_id)
       AND NOT EXISTS (SELECT 1 FROM PartnerProfessor WHERE person_id = @person_id)
       AND NOT EXISTS (SELECT 1 FROM CompanyRepresentative WHERE person_id = @person_id)
        THROW 50004, 'Only GIU academics, partner professors and company representatives can be interviewers.', 1;
    IF NULLIF(LTRIM(RTRIM(@role)), '') IS NULL
        THROW 50001, 'The interviewer role is required (for example Technical Interviewer).', 1;
    IF EXISTS (SELECT 1 FROM Interviewer WHERE person_id = @person_id)
        THROW 50002, 'This person is already registered as an interviewer.', 1;

    INSERT INTO Interviewer (person_id, role) VALUES (@person_id, @role);
    SET @interviewer_id = SCOPE_IDENTITY();
    SELECT CONCAT('Interviewer registered with interviewer ID ', @interviewer_id, '.') AS Message, @interviewer_id AS NewId;
END;
GO

-- 1.10  Add a new faculty
CREATE OR ALTER PROCEDURE dbo.AddFaculty
    @name        VARCHAR(150),
    @description VARCHAR(500),
    @faculty_id  INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@name)), '') IS NULL
        THROW 50001, 'Faculty name is required.', 1;
    IF EXISTS (SELECT 1 FROM Faculty WHERE name = @name)
        THROW 50002, 'A faculty with this name already exists. Use a different name.', 1;

    INSERT INTO Faculty (name, description) VALUES (@name, @description);
    SET @faculty_id = SCOPE_IDENTITY();
    SELECT CONCAT('Faculty "', @name, '" was added with ID ', @faculty_id, '.') AS Message, @faculty_id AS NewId;
END;
GO

-- 1.11  Add a new department to a faculty
CREATE OR ALTER PROCEDURE dbo.AddDepartment
    @name        VARCHAR(150),
    @description VARCHAR(500),
    @faculty_id  INT,
    @dept_id     INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@name)), '') IS NULL
        THROW 50001, 'Department name is required.', 1;
    IF NOT EXISTS (SELECT 1 FROM Faculty WHERE faculty_id = @faculty_id)
        THROW 50003, 'The selected faculty does not exist. Choose a faculty from the list.', 1;
    IF EXISTS (SELECT 1 FROM Department WHERE name = @name AND faculty_id = @faculty_id)
        THROW 50002, 'This faculty already has a department with this name.', 1;

    INSERT INTO Department (name, description, faculty_id) VALUES (@name, @description, @faculty_id);
    SET @dept_id = SCOPE_IDENTITY();
    SELECT CONCAT('Department "', @name, '" was added with ID ', @dept_id, '.') AS Message, @dept_id AS NewId;
END;
GO

-- 1.12  Add a new degree program to a department
CREATE OR ALTER PROCEDURE dbo.AddProgram
    @name               VARCHAR(150),
    @degree_level       VARCHAR(30),
    @total_credit_hours INT,
    @description        VARCHAR(500),
    @dept_id            INT,
    @program_id         INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@name)), '') IS NULL
        THROW 50001, 'Program name is required.', 1;
    IF @degree_level IS NULL OR @degree_level NOT IN ('Bachelor', 'Master', 'PhD')
        THROW 50001, 'Degree level must be Bachelor, Master or PhD.', 1;
    IF @total_credit_hours IS NULL OR @total_credit_hours NOT BETWEEN 1 AND 400
        THROW 50001, 'Total credit hours must be a number between 1 and 400.', 1;
    IF NOT EXISTS (SELECT 1 FROM Department WHERE dept_id = @dept_id)
        THROW 50003, 'The selected department does not exist. Choose a department from the list.', 1;
    IF EXISTS (SELECT 1 FROM Program WHERE name = @name AND dept_id = @dept_id)
        THROW 50002, 'This department already offers a program with this name.', 1;

    INSERT INTO Program (name, degree_level, total_credit_hours, description, dept_id)
    VALUES (@name, @degree_level, @total_credit_hours, @description, @dept_id);
    SET @program_id = SCOPE_IDENTITY();
    SELECT CONCAT('Program "', @name, '" was added with ID ', @program_id, '.') AS Message, @program_id AS NewId;
END;
GO

-- 1.13  Classify a program under an academic field
CREATE OR ALTER PROCEDURE dbo.ClassifyProgram
    @program_id INT,
    @field_id   INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Program WHERE program_id = @program_id)
        THROW 50003, 'Program not found. Choose a program from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM Field WHERE field_id = @field_id)
        THROW 50003, 'Field not found. Choose a field from the list.', 1;
    IF EXISTS (SELECT 1 FROM ProgramField WHERE program_id = @program_id AND field_id = @field_id)
        THROW 50002, 'The program is already classified under this field.', 1;

    INSERT INTO ProgramField (program_id, field_id) VALUES (@program_id, @field_id);
    SELECT 'Program classified under the field.' AS Message, @program_id AS NewId;
END;
GO

-- 1.14  Add a new course to a program
CREATE OR ALTER PROCEDURE dbo.AddCourse
    @code         VARCHAR(20),
    @title        VARCHAR(150),
    @credit_hours INT,
    @level        INT,
    @program_id   INT,
    @course_id    INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@code)), '') IS NULL OR NULLIF(LTRIM(RTRIM(@title)), '') IS NULL
        THROW 50001, 'Course code and title are required.', 1;
    IF EXISTS (SELECT 1 FROM Course WHERE code = @code)
        THROW 50002, 'A course with this code already exists. Use a different course code.', 1;
    IF @credit_hours IS NULL OR @credit_hours NOT BETWEEN 1 AND 30
        THROW 50001, 'Credit hours must be between 1 and 30.', 1;
    IF @level IS NULL OR @level NOT BETWEEN 1 AND 10
        THROW 50001, 'Course level (semester) must be between 1 and 10.', 1;
    IF NOT EXISTS (SELECT 1 FROM Program WHERE program_id = @program_id)
        THROW 50003, 'The selected program does not exist. Choose a program from the list.', 1;

    INSERT INTO Course (code, title, credit_hours, level, program_id)
    VALUES (@code, @title, @credit_hours, @level, @program_id);
    SET @course_id = SCOPE_IDENTITY();
    SELECT CONCAT('Course ', @code, ' "', @title, '" was added with ID ', @course_id, '.') AS Message, @course_id AS NewId;
END;
GO

-- 1.15  Record that a course requires another course as a prerequisite
CREATE OR ALTER PROCEDURE dbo.AddPrerequisite
    @course_id        INT,
    @prereq_course_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @course_id)
       OR NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @prereq_course_id)
        THROW 50003, 'Course not found. Choose both courses from the list.', 1;
    IF @course_id = @prereq_course_id
        THROW 50004, 'A course cannot be a prerequisite of itself. Choose a different course.', 1;
    IF EXISTS (SELECT 1 FROM Prerequisite WHERE course_id = @course_id AND prereq_course_id = @prereq_course_id)
        THROW 50002, 'This prerequisite is already recorded.', 1;
    IF EXISTS (SELECT 1 FROM Prerequisite WHERE course_id = @prereq_course_id AND prereq_course_id = @course_id)
        THROW 50004, 'This would create a circular prerequisite (each course would require the other).', 1;

    INSERT INTO Prerequisite (course_id, prereq_course_id) VALUES (@course_id, @prereq_course_id);
    SELECT 'Prerequisite recorded.' AS Message, @course_id AS NewId;
END;
GO

-- 1.16  Add a new academic field
CREATE OR ALTER PROCEDURE dbo.AddField
    @name        VARCHAR(100),
    @description VARCHAR(500),
    @field_id    INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@name)), '') IS NULL
        THROW 50001, 'Field name is required.', 1;
    IF EXISTS (SELECT 1 FROM Field WHERE name = @name)
        THROW 50002, 'A field with this name already exists.', 1;

    INSERT INTO Field (name, description) VALUES (@name, @description);
    SET @field_id = SCOPE_IDENTITY();
    SELECT CONCAT('Field "', @name, '" was added with ID ', @field_id, '.') AS Message, @field_id AS NewId;
END;
GO

-- 1.17  Add a new research area under an academic field
CREATE OR ALTER PROCEDURE dbo.AddResearchArea
    @name        VARCHAR(150),
    @description VARCHAR(500),
    @field_id    INT,
    @area_id     INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@name)), '') IS NULL
        THROW 50001, 'Research area name is required.', 1;
    IF NOT EXISTS (SELECT 1 FROM Field WHERE field_id = @field_id)
        THROW 50003, 'Field not found. Choose a field from the list.', 1;
    IF EXISTS (SELECT 1 FROM ResearchArea WHERE name = @name)
        THROW 50002, 'A research area with this name already exists.', 1;

    INSERT INTO ResearchArea (name, description, field_id) VALUES (@name, @description, @field_id);
    SET @area_id = SCOPE_IDENTITY();
    SELECT CONCAT('Research area "', @name, '" was added with ID ', @area_id, '.') AS Message, @area_id AS NewId;
END;
GO

-- 1.18  Add a new skill
CREATE OR ALTER PROCEDURE dbo.AddSkill
    @name        VARCHAR(100),
    @category    VARCHAR(50),
    @description VARCHAR(500),
    @skill_id    INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@name)), '') IS NULL
        THROW 50001, 'Skill name is required.', 1;
    IF EXISTS (SELECT 1 FROM Skill WHERE name = @name)
        THROW 50002, 'A skill with this name already exists.', 1;

    INSERT INTO Skill (name, category, description) VALUES (@name, @category, @description);
    SET @skill_id = SCOPE_IDENTITY();
    SELECT CONCAT('Skill "', @name, '" was added with ID ', @skill_id, '.') AS Message, @skill_id AS NewId;
END;
GO

-- 1.19  Add a new partner university
CREATE OR ALTER PROCEDURE dbo.AddPartnerUniversity
    @name               VARCHAR(150),
    @country            VARCHAR(60),
    @city               VARCHAR(60),
    @description        VARCHAR(500),
    @partnership_status VARCHAR(30),
    @contact_info       VARCHAR(300),
    @uni_id             INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @partnership_status = ISNULL(NULLIF(@partnership_status, ''), 'Prospective');

    IF NULLIF(LTRIM(RTRIM(@name)), '') IS NULL OR NULLIF(LTRIM(RTRIM(@country)), '') IS NULL
        THROW 50001, 'University name and country are required.', 1;
    IF EXISTS (SELECT 1 FROM PartnerUniversity WHERE name = @name)
        THROW 50002, 'A partner university with this name already exists.', 1;
    IF @partnership_status NOT IN ('Prospective', 'Active', 'Suspended', 'Ended')
        THROW 50001, 'Partnership status must be Prospective, Active, Suspended or Ended.', 1;

    INSERT INTO PartnerUniversity (name, country, city, description, partnership_status, contact_info)
    VALUES (@name, @country, @city, @description, @partnership_status, @contact_info);
    SET @uni_id = SCOPE_IDENTITY();
    SELECT CONCAT('Partner university "', @name, '" was added with ID ', @uni_id, '.') AS Message, @uni_id AS NewId;
END;
GO

-- 1.20  Add a department to a partner university
CREATE OR ALTER PROCEDURE dbo.AddPartnerDepartment
    @name           VARCHAR(150),
    @description    VARCHAR(500),
    @partner_uni_id INT,
    @pdept_id       INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@name)), '') IS NULL
        THROW 50001, 'Department name is required.', 1;
    IF NOT EXISTS (SELECT 1 FROM PartnerUniversity WHERE uni_id = @partner_uni_id)
        THROW 50003, 'Partner university not found. Choose a university from the list.', 1;
    IF EXISTS (SELECT 1 FROM PartnerDepartment WHERE name = @name AND partner_uni_id = @partner_uni_id)
        THROW 50002, 'This university already has a department with this name.', 1;

    INSERT INTO PartnerDepartment (name, description, partner_uni_id) VALUES (@name, @description, @partner_uni_id);
    SET @pdept_id = SCOPE_IDENTITY();
    SELECT CONCAT('Partner department "', @name, '" was added with ID ', @pdept_id, '.') AS Message, @pdept_id AS NewId;
END;
GO

-- 1.21  Add a program offered by a partner department and classify it under a field
CREATE OR ALTER PROCEDURE dbo.AddPartnerProgram
    @name         VARCHAR(150),
    @degree_level VARCHAR(30),
    @description  VARCHAR(500),
    @pdept_id     INT,
    @field_id     INT,
    @pprog_id     INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@name)), '') IS NULL
        THROW 50001, 'Program name is required.', 1;
    IF @degree_level IS NULL OR @degree_level NOT IN ('Bachelor', 'Master', 'PhD')
        THROW 50001, 'Degree level must be Bachelor, Master or PhD.', 1;
    IF NOT EXISTS (SELECT 1 FROM PartnerDepartment WHERE pdept_id = @pdept_id)
        THROW 50003, 'Partner department not found. Choose a department from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM Field WHERE field_id = @field_id)
        THROW 50003, 'Field not found. Choose a field from the list.', 1;
    IF EXISTS (SELECT 1 FROM PartnerProgram WHERE name = @name AND pdept_id = @pdept_id)
        THROW 50002, 'This partner department already offers a program with this name.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO PartnerProgram (name, degree_level, description, pdept_id)
        VALUES (@name, @degree_level, @description, @pdept_id);
        SET @pprog_id = SCOPE_IDENTITY();
        INSERT INTO PartnerProgramField (pprog_id, field_id) VALUES (@pprog_id, @field_id);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('Partner program "', @name, '" was added with ID ', @pprog_id, '.') AS Message, @pprog_id AS NewId;
END;
GO

/* ---------------------------------------------------------------------------
   SECTION 2 - COOPERATION COORDINATOR
   --------------------------------------------------------------------------- */

-- 2.1  Create a mobility agreement with a partner university
CREATE OR ALTER PROCEDURE dbo.CreateMobilityAgreement
    @title               VARCHAR(200),
    @scope               VARCHAR(500),
    @start_date          DATE,
    @end_date            DATE,
    @partner_uni_id      INT,
    @coordinator_id      INT,
    @exchange_terms      VARCHAR(500),
    @double_degree_terms VARCHAR(500),
    @seat_quota          INT,
    @tuition_arrangement VARCHAR(300),
    @agreement_id        INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@title)), '') IS NULL
        THROW 50001, 'Agreement title is required.', 1;
    IF @start_date IS NULL OR @end_date IS NULL
        THROW 50001, 'Start and end dates are required.', 1;
    IF @end_date <= @start_date
        THROW 50001, 'The end date must be after the start date. Correct the dates and try again.', 1;
    IF @end_date < CAST(GETDATE() AS DATE)
        THROW 50001, 'The end date is in the past. A new agreement must still be valid today or later.', 1;
    IF NOT EXISTS (SELECT 1 FROM PartnerUniversity WHERE uni_id = @partner_uni_id)
        THROW 50003, 'Partner university not found. Choose a university from the list.', 1;
    IF EXISTS (SELECT 1 FROM PartnerUniversity WHERE uni_id = @partner_uni_id AND partnership_status IN ('Suspended', 'Ended'))
        THROW 50004, 'The partnership with this university is suspended or ended. Reactivate it before creating an agreement.', 1;
    IF NOT EXISTS (SELECT 1 FROM CooperationCoordinator WHERE person_id = @coordinator_id)
        THROW 50004, 'The coordinator must be a registered cooperation coordinator.', 1;
    IF @seat_quota IS NULL OR @seat_quota <= 0
        THROW 50001, 'The seat quota must be a positive number of seats.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO CooperationAgreement (title, scope, start_date, end_date, status, agreement_type, partner_uni_id, coordinator_id)
        VALUES (@title, @scope, @start_date, @end_date, 'Active', 'Mobility', @partner_uni_id, @coordinator_id);
        SET @agreement_id = SCOPE_IDENTITY();
        INSERT INTO MobilityAgreement (agreement_id, exchange_terms, double_degree_terms, seat_quota, tuition_arrangement)
        VALUES (@agreement_id, @exchange_terms, @double_degree_terms, @seat_quota, @tuition_arrangement);
        -- a prospective partner becomes an active partner once an agreement is signed
        UPDATE PartnerUniversity SET partnership_status = 'Active'
        WHERE uni_id = @partner_uni_id AND partnership_status = 'Prospective';
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('Mobility agreement "', @title, '" was created with ID ', @agreement_id, '.') AS Message, @agreement_id AS NewId;
END;
GO

-- 2.2  Create a research agreement with a partner university
CREATE OR ALTER PROCEDURE dbo.CreateResearchAgreement
    @title             VARCHAR(200),
    @scope             VARCHAR(500),
    @start_date        DATE,
    @end_date          DATE,
    @partner_uni_id    INT,
    @coordinator_id    INT,
    @ip_terms          VARCHAR(500),
    @funding_framework VARCHAR(300),
    @agreement_id      INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@title)), '') IS NULL
        THROW 50001, 'Agreement title is required.', 1;
    IF @start_date IS NULL OR @end_date IS NULL
        THROW 50001, 'Start and end dates are required.', 1;
    IF @end_date <= @start_date
        THROW 50001, 'The end date must be after the start date. Correct the dates and try again.', 1;
    IF @end_date < CAST(GETDATE() AS DATE)
        THROW 50001, 'The end date is in the past. A new agreement must still be valid today or later.', 1;
    IF NOT EXISTS (SELECT 1 FROM PartnerUniversity WHERE uni_id = @partner_uni_id)
        THROW 50003, 'Partner university not found. Choose a university from the list.', 1;
    IF EXISTS (SELECT 1 FROM PartnerUniversity WHERE uni_id = @partner_uni_id AND partnership_status IN ('Suspended', 'Ended'))
        THROW 50004, 'The partnership with this university is suspended or ended. Reactivate it before creating an agreement.', 1;
    IF NOT EXISTS (SELECT 1 FROM CooperationCoordinator WHERE person_id = @coordinator_id)
        THROW 50004, 'The coordinator must be a registered cooperation coordinator.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO CooperationAgreement (title, scope, start_date, end_date, status, agreement_type, partner_uni_id, coordinator_id)
        VALUES (@title, @scope, @start_date, @end_date, 'Active', 'Research', @partner_uni_id, @coordinator_id);
        SET @agreement_id = SCOPE_IDENTITY();
        INSERT INTO ResearchAgreement (agreement_id, ip_terms, funding_framework)
        VALUES (@agreement_id, @ip_terms, @funding_framework);
        UPDATE PartnerUniversity SET partnership_status = 'Active'
        WHERE uni_id = @partner_uni_id AND partnership_status = 'Prospective';
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('Research agreement "', @title, '" was created with ID ', @agreement_id, '.') AS Message, @agreement_id AS NewId;
END;
GO

-- 2.3  Create a general memorandum of understanding
CREATE OR ALTER PROCEDURE dbo.CreateGeneralMoU
    @title          VARCHAR(200),
    @scope          VARCHAR(500),
    @start_date     DATE,
    @end_date       DATE,
    @partner_uni_id INT,
    @coordinator_id INT,
    @intent         VARCHAR(500),
    @collab_scope   VARCHAR(500),
    @renewal_terms  VARCHAR(300),
    @agreement_id   INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@title)), '') IS NULL
        THROW 50001, 'Agreement title is required.', 1;
    IF @start_date IS NULL OR @end_date IS NULL
        THROW 50001, 'Start and end dates are required.', 1;
    IF @end_date <= @start_date
        THROW 50001, 'The end date must be after the start date. Correct the dates and try again.', 1;
    IF @end_date < CAST(GETDATE() AS DATE)
        THROW 50001, 'The end date is in the past. A new agreement must still be valid today or later.', 1;
    IF NOT EXISTS (SELECT 1 FROM PartnerUniversity WHERE uni_id = @partner_uni_id)
        THROW 50003, 'Partner university not found. Choose a university from the list.', 1;
    IF EXISTS (SELECT 1 FROM PartnerUniversity WHERE uni_id = @partner_uni_id AND partnership_status IN ('Suspended', 'Ended'))
        THROW 50004, 'The partnership with this university is suspended or ended. Reactivate it before creating an agreement.', 1;
    IF NOT EXISTS (SELECT 1 FROM CooperationCoordinator WHERE person_id = @coordinator_id)
        THROW 50004, 'The coordinator must be a registered cooperation coordinator.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO CooperationAgreement (title, scope, start_date, end_date, status, agreement_type, partner_uni_id, coordinator_id)
        VALUES (@title, @scope, @start_date, @end_date, 'Active', 'GeneralMoU', @partner_uni_id, @coordinator_id);
        SET @agreement_id = SCOPE_IDENTITY();
        INSERT INTO GeneralMoU (agreement_id, intent, collab_scope, renewal_terms)
        VALUES (@agreement_id, @intent, @collab_scope, @renewal_terms);
        UPDATE PartnerUniversity SET partnership_status = 'Active'
        WHERE uni_id = @partner_uni_id AND partnership_status = 'Prospective';
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('Memorandum of understanding "', @title, '" was created with ID ', @agreement_id, '.') AS Message, @agreement_id AS NewId;
END;
GO

-- 2.4  Add an eligible GIU program to a mobility agreement
CREATE OR ALTER PROCEDURE dbo.AddAgreementProgram
    @agreement_id INT,
    @program_id   INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM MobilityAgreement WHERE agreement_id = @agreement_id)
        THROW 50004, 'Programs can only be added to an existing mobility agreement. Choose a mobility agreement.', 1;
    IF NOT EXISTS (SELECT 1 FROM Program WHERE program_id = @program_id)
        THROW 50003, 'Program not found. Choose a program from the list.', 1;
    IF EXISTS (SELECT 1 FROM AgreementProgram WHERE agreement_id = @agreement_id AND program_id = @program_id)
        THROW 50002, 'This program is already eligible under the agreement.', 1;

    INSERT INTO AgreementProgram (agreement_id, program_id) VALUES (@agreement_id, @program_id);
    SELECT 'Program added to the mobility agreement.' AS Message, @agreement_id AS NewId;
END;
GO

-- 2.5  Add an eligible semester to a mobility agreement
CREATE OR ALTER PROCEDURE dbo.AddAgreementSemester
    @agreement_id INT,
    @semester     VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM MobilityAgreement WHERE agreement_id = @agreement_id)
        THROW 50004, 'Semesters can only be added to an existing mobility agreement. Choose a mobility agreement.', 1;
    IF NULLIF(LTRIM(RTRIM(@semester)), '') IS NULL
        THROW 50001, 'The semester is required (for example Winter or Summer).', 1;
    IF EXISTS (SELECT 1 FROM AgreementSemester WHERE agreement_id = @agreement_id AND semester = @semester)
        THROW 50002, 'This semester is already eligible under the agreement.', 1;

    INSERT INTO AgreementSemester (agreement_id, semester) VALUES (@agreement_id, @semester);
    SELECT 'Semester added to the mobility agreement.' AS Message, @agreement_id AS NewId;
END;
GO

-- 2.6  Add a covered research area to a research agreement
CREATE OR ALTER PROCEDURE dbo.AddAgreementResearchArea
    @agreement_id INT,
    @area_id      INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM ResearchAgreement WHERE agreement_id = @agreement_id)
        THROW 50004, 'Research areas can only be added to an existing research agreement.', 1;
    IF NOT EXISTS (SELECT 1 FROM ResearchArea WHERE area_id = @area_id)
        THROW 50003, 'Research area not found. Choose an area from the list.', 1;
    IF EXISTS (SELECT 1 FROM AgreementResearchArea WHERE agreement_id = @agreement_id AND area_id = @area_id)
        THROW 50002, 'This research area is already covered by the agreement.', 1;

    INSERT INTO AgreementResearchArea (agreement_id, area_id) VALUES (@agreement_id, @area_id);
    SELECT 'Research area added to the research agreement.' AS Message, @agreement_id AS NewId;
END;
GO

-- 2.7  Update the status of a cooperation agreement
CREATE OR ALTER PROCEDURE dbo.UpdateAgreementStatus
    @agreement_id INT,
    @status       VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @old VARCHAR(30), @end DATE, @msg NVARCHAR(400);
    SELECT @old = status, @end = end_date FROM CooperationAgreement WHERE agreement_id = @agreement_id;

    IF @old IS NULL
        THROW 50003, 'Agreement not found. Choose an agreement from the list.', 1;
    IF @status IS NULL OR @status NOT IN ('Draft', 'Active', 'Suspended', 'Expired', 'Terminated')
        THROW 50001, 'Invalid status. Use Draft, Active, Suspended, Expired or Terminated.', 1;
    IF @old = @status
    BEGIN
        SET @msg = CONCAT('The agreement is already ', @old, '. Choose a different status.');
        THROW 50004, @msg, 1;
    END;
    IF @old = 'Terminated'
        THROW 50004, 'A terminated agreement cannot be changed. Create a new agreement instead.', 1;
    IF @status = 'Active' AND @end < CAST(GETDATE() AS DATE)
        THROW 50004, 'The agreement''s end date has passed, so it cannot be made Active. Create a new agreement or mark it Expired.', 1;

    UPDATE CooperationAgreement SET status = @status WHERE agreement_id = @agreement_id;
    SELECT CONCAT('Agreement status changed from ', @old, ' to ', @status, '.') AS Message, @agreement_id AS NewId;
END;
GO

-- 2.11  Schedule a visit by a partner professor to a GIU faculty
CREATE OR ALTER PROCEDURE dbo.ScheduleProfessorVisit
    @partner_prof_id   INT,
    @host_faculty_id   INT,
    @coordinator_id    INT,
    @agreement_id      INT,
    @start_date        DATE,
    @end_date          DATE,
    @purpose           VARCHAR(300),
    @travel_arr        VARCHAR(300),
    @accommodation_arr VARCHAR(300),
    @visit_id          INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @agr_status VARCHAR(30), @agr_uni INT, @agr_start DATE, @agr_end DATE, @prof_uni INT;

    SELECT @prof_uni = pd.partner_uni_id
    FROM PartnerProfessor pp JOIN PartnerDepartment pd ON pd.pdept_id = pp.pdept_id
    WHERE pp.person_id = @partner_prof_id;

    SELECT @agr_status = status, @agr_uni = partner_uni_id, @agr_start = start_date, @agr_end = end_date
    FROM CooperationAgreement WHERE agreement_id = @agreement_id;

    IF @prof_uni IS NULL
        THROW 50003, 'Partner professor not found. Choose a professor from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM Faculty WHERE faculty_id = @host_faculty_id)
        THROW 50003, 'Host faculty not found. Choose a faculty from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM CooperationCoordinator WHERE person_id = @coordinator_id)
        THROW 50004, 'The coordinator must be a registered cooperation coordinator.', 1;
    IF @agr_status IS NULL
        THROW 50003, 'Agreement not found. Choose an agreement from the list.', 1;
    IF @agr_status <> 'Active'
        THROW 50004, 'Visits can only be scheduled under an Active agreement. Choose another agreement or reactivate it.', 1;
    IF @agr_uni <> @prof_uni
        THROW 50004, 'The professor''s university is not the partner of this agreement. Choose an agreement with the professor''s university.', 1;
    IF @start_date IS NULL OR @end_date IS NULL OR @end_date < @start_date
        THROW 50001, 'Enter a start date and an end date that is on or after the start date.', 1;
    IF @start_date < CAST(GETDATE() AS DATE)
        THROW 50001, 'The visit cannot start in the past. Choose a start date from today on.', 1;
    IF @start_date < @agr_start OR @end_date > @agr_end
        THROW 50004, 'The visit must take place while the agreement is valid. Choose dates inside the agreement period.', 1;
    IF EXISTS (SELECT 1 FROM ProfessorVisit
               WHERE partner_prof_id = @partner_prof_id AND status <> 'Cancelled'
                 AND start_date <= @end_date AND end_date >= @start_date)
        THROW 50004, 'The professor already has a visit in this period. Choose other dates.', 1;

    INSERT INTO ProfessorVisit (partner_prof_id, host_faculty_id, coordinator_id, agreement_id, start_date, end_date,
                                purpose, travel_arr, accommodation_arr, status)
    VALUES (@partner_prof_id, @host_faculty_id, @coordinator_id, @agreement_id, @start_date, @end_date,
            @purpose, @travel_arr, @accommodation_arr, 'Scheduled');
    SET @visit_id = SCOPE_IDENTITY();

    INSERT INTO Notification (recipient_id, message, category, urgency)
    VALUES (@partner_prof_id, CONCAT('A visit to GIU was scheduled for you from ', CONVERT(VARCHAR(10), @start_date, 23),
                                     ' to ', CONVERT(VARCHAR(10), @end_date, 23), '.'), 'Visit', 'Normal');

    SELECT CONCAT('Visit scheduled with ID ', @visit_id, '.') AS Message, @visit_id AS NewId;
END;
GO

-- 2.12  Add an activity to a visit's agenda (sequence number assigned automatically)
CREATE OR ALTER PROCEDURE dbo.AddAgendaItem
    @visit_id      INT,
    @activity_type VARCHAR(30),
    @title         VARCHAR(200),
    @date_time     DATETIME,
    @location      VARCHAR(100),
    @audience      VARCHAR(100),
    @seq_no        INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @status VARCHAR(30), @start DATE, @end DATE;
    SELECT @status = status, @start = start_date, @end = end_date FROM ProfessorVisit WHERE visit_id = @visit_id;

    IF @status IS NULL
        THROW 50003, 'Visit not found. Choose a visit from the list.', 1;
    IF @status IN ('Completed', 'Cancelled')
        THROW 50004, 'The agenda of a completed or cancelled visit cannot be changed.', 1;
    IF @activity_type IS NULL OR @activity_type NOT IN ('Lecture', 'Seminar', 'Workshop', 'Meeting', 'Lab Visit', 'Social', 'Other')
        THROW 50001, 'Activity type must be Lecture, Seminar, Workshop, Meeting, Lab Visit, Social or Other.', 1;
    IF NULLIF(LTRIM(RTRIM(@title)), '') IS NULL
        THROW 50001, 'The activity title is required.', 1;
    IF @date_time IS NULL OR CAST(@date_time AS DATE) NOT BETWEEN @start AND @end
    BEGIN
        DECLARE @msg NVARCHAR(400) = CONCAT('The activity must take place during the visit (',
            CONVERT(VARCHAR(10), @start, 23), ' to ', CONVERT(VARCHAR(10), @end, 23), '). Choose a date in that range.');
        THROW 50001, @msg, 1;
    END;

    SELECT @seq_no = ISNULL(MAX(seq_no), 0) + 1 FROM AgendaItem WHERE visit_id = @visit_id;

    INSERT INTO AgendaItem (visit_id, seq_no, activity_type, title, date_time, location, audience)
    VALUES (@visit_id, @seq_no, @activity_type, @title, @date_time, @location, @audience);

    SELECT CONCAT('Agenda item added as item number ', @seq_no, '.') AS Message, @seq_no AS NewId;
END;
GO

-- 2.13  Send the visit agenda to the visiting professor and the coordinator
CREATE OR ALTER PROCEDURE dbo.NotifyVisitAgenda
    @visit_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @prof INT, @coord INT, @agenda VARCHAR(MAX), @msg VARCHAR(500);
    SELECT @prof = partner_prof_id, @coord = coordinator_id FROM ProfessorVisit WHERE visit_id = @visit_id;

    IF @prof IS NULL
        THROW 50003, 'Visit not found. Choose a visit from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM AgendaItem WHERE visit_id = @visit_id)
        THROW 50004, 'This visit has no agenda items yet. Add agenda items before sending the agenda.', 1;

    SELECT @agenda = STRING_AGG(CAST(CONCAT(seq_no, ') ', FORMAT(date_time, 'dd MMM HH:mm'), ' ', title) AS VARCHAR(MAX)), '; ')
                     WITHIN GROUP (ORDER BY seq_no)
    FROM AgendaItem WHERE visit_id = @visit_id;

    SET @msg = LEFT(CONCAT('Agenda of visit #', @visit_id, ': ', @agenda), 500);

    INSERT INTO Notification (recipient_id, message, category, urgency)
    VALUES (@prof, @msg, 'Visit', 'Normal'), (@coord, @msg, 'Visit', 'Normal');

    SELECT @msg AS Message, @visit_id AS NewId;
END;
GO

-- 2.14  Update the status of a professor visit
CREATE OR ALTER PROCEDURE dbo.UpdateVisitStatus
    @visit_id INT,
    @status   VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @old VARCHAR(30), @prof INT;
    SELECT @old = status, @prof = partner_prof_id FROM ProfessorVisit WHERE visit_id = @visit_id;

    IF @old IS NULL
        THROW 50003, 'Visit not found. Choose a visit from the list.', 1;
    IF @status IS NULL OR @status NOT IN ('Requested', 'Scheduled', 'Confirmed', 'Cancelled', 'Completed')
        THROW 50001, 'Invalid status. Use Requested, Scheduled, Confirmed or Cancelled.', 1;
    IF @status = 'Completed'
        THROW 50004, 'To complete a visit use "Complete visit" so that the follow-up report is recorded.', 1;
    IF @old IN ('Completed', 'Cancelled')
        THROW 50004, 'A completed or cancelled visit cannot change status.', 1;
    IF @old = @status
        THROW 50004, 'The visit already has this status. Choose a different status.', 1;

    UPDATE ProfessorVisit SET status = @status WHERE visit_id = @visit_id;
    INSERT INTO Notification (recipient_id, message, category, urgency)
    VALUES (@prof, CONCAT('The status of your visit #', @visit_id, ' is now ', @status, '.'), 'Visit', 'Normal');

    SELECT CONCAT('Visit status changed from ', @old, ' to ', @status, '.') AS Message, @visit_id AS NewId;
END;
GO

-- 2.15  Close a completed visit with its follow-up report
CREATE OR ALTER PROCEDURE dbo.CompleteProfessorVisit
    @visit_id         INT,
    @follow_up_report VARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @status VARCHAR(30), @start DATE;
    SELECT @status = status, @start = start_date FROM ProfessorVisit WHERE visit_id = @visit_id;

    IF @status IS NULL
        THROW 50003, 'Visit not found. Choose a visit from the list.', 1;
    IF @status IN ('Completed', 'Cancelled')
        THROW 50004, 'This visit is already completed or was cancelled.', 1;
    IF @start > CAST(GETDATE() AS DATE)
        THROW 50004, 'A visit that has not started yet cannot be completed.', 1;
    IF NULLIF(LTRIM(RTRIM(@follow_up_report)), '') IS NULL
        THROW 50001, 'The follow-up report is required to complete a visit.', 1;

    UPDATE ProfessorVisit SET status = 'Completed', follow_up_report = @follow_up_report WHERE visit_id = @visit_id;
    SELECT 'Visit completed and follow-up report saved.' AS Message, @visit_id AS NewId;
END;
GO

-- 2.16  Record an outcome of a professor visit
CREATE OR ALTER PROCEDURE dbo.AddVisitOutcome
    @visit_id INT,
    @outcome  VARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @status VARCHAR(30), @start DATE;
    SELECT @status = status, @start = start_date FROM ProfessorVisit WHERE visit_id = @visit_id;

    IF @status IS NULL
        THROW 50003, 'Visit not found. Choose a visit from the list.', 1;
    IF @status = 'Cancelled'
        THROW 50004, 'Outcomes cannot be recorded for a cancelled visit.', 1;
    IF @start > CAST(GETDATE() AS DATE)
        THROW 50004, 'Outcomes can only be recorded once the visit has started.', 1;
    IF NULLIF(LTRIM(RTRIM(@outcome)), '') IS NULL
        THROW 50001, 'The outcome text is required.', 1;
    IF EXISTS (SELECT 1 FROM VisitOutcome WHERE visit_id = @visit_id AND outcome = @outcome)
        THROW 50002, 'This outcome is already recorded for the visit.', 1;

    INSERT INTO VisitOutcome (visit_id, outcome) VALUES (@visit_id, @outcome);
    SELECT 'Visit outcome recorded.' AS Message, @visit_id AS NewId;
END;
GO

/* ---------------------------------------------------------------------------
   SECTION 3 - PROGRAM COORDINATOR
   --------------------------------------------------------------------------- */

-- 3.1  Create a short program (workshop, summer or winter school) hosted by GIU or a partner
--      (@host_uni_id NULL = hosted by GIU)
CREATE OR ALTER PROCEDURE dbo.CreateShortProgram
    @title                VARCHAR(200),
    @description          VARCHAR(1000),
    @app_open_date        DATE,
    @app_close_date       DATE,
    @capacity             INT,
    @location_mode        VARCHAR(30),
    @agreement_id         INT,
    @duration             VARCHAR(50),
    @location             VARCHAR(100),
    @hosting_arrangements VARCHAR(300),
    @host_uni_id          INT,
    @opp_id               INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@title)), '') IS NULL
        THROW 50001, 'The title is required.', 1;
    IF @app_open_date IS NULL OR @app_close_date IS NULL
        THROW 50001, 'The application opening and closing dates are required.', 1;
    IF @app_close_date < @app_open_date
        THROW 50001, 'The closing date must be on or after the opening date. Correct the dates.', 1;
    IF @app_close_date < CAST(GETDATE() AS DATE)
        THROW 50001, 'The closing date is in the past. Choose a closing date from today on.', 1;
    IF @capacity IS NULL OR @capacity <= 0
        THROW 50001, 'Capacity must be a positive number of seats.', 1;
    IF @location_mode IS NULL OR @location_mode NOT IN ('Onsite', 'Online', 'Hybrid')
        THROW 50001, 'Location mode must be Onsite, Online or Hybrid.', 1;
    IF @agreement_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM CooperationAgreement WHERE agreement_id = @agreement_id)
        THROW 50003, 'Agreement not found. Choose an agreement from the list or leave it empty.', 1;
    IF @agreement_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM CooperationAgreement WHERE agreement_id = @agreement_id AND status = 'Active')
        THROW 50004, 'The selected agreement is not Active. Choose an active agreement or leave it empty.', 1;
    IF @host_uni_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM PartnerUniversity WHERE uni_id = @host_uni_id)
        THROW 50003, 'Host university not found. Choose a university from the list, or leave it empty for GIU.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Opportunity (title, description, app_open_date, app_close_date, capacity, location_mode, status, opp_type, agreement_id)
        VALUES (@title, @description, @app_open_date, @app_close_date, @capacity, @location_mode, 'Open', 'ShortProgram', @agreement_id);
        SET @opp_id = SCOPE_IDENTITY();
        INSERT INTO ShortProgram (opp_id, duration, location, hosting_arrangements, host_uni_id)
        VALUES (@opp_id, @duration, @location, @hosting_arrangements, @host_uni_id);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('Short program "', @title, '" was created with ID ', @opp_id, '.') AS Message, @opp_id AS NewId;
END;
GO

-- 3.2  Create a mobility program (exchange or double degree); NULL university = GIU
CREATE OR ALTER PROCEDURE dbo.CreateMobilityProgram
    @title          VARCHAR(200),
    @description    VARCHAR(1000),
    @app_open_date  DATE,
    @app_close_date DATE,
    @capacity       INT,
    @location_mode  VARCHAR(30),
    @agreement_id   INT,
    @mobility_type  VARCHAR(50),
    @duration       VARCHAR(50),
    @sending_uni_id INT,
    @host_uni_id    INT,
    @opp_id         INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(LTRIM(RTRIM(@title)), '') IS NULL
        THROW 50001, 'The title is required.', 1;
    IF @app_open_date IS NULL OR @app_close_date IS NULL
        THROW 50001, 'The application opening and closing dates are required.', 1;
    IF @app_close_date < @app_open_date
        THROW 50001, 'The closing date must be on or after the opening date. Correct the dates.', 1;
    IF @app_close_date < CAST(GETDATE() AS DATE)
        THROW 50001, 'The closing date is in the past. Choose a closing date from today on.', 1;
    IF @capacity IS NULL OR @capacity <= 0
        THROW 50001, 'Capacity must be a positive number of seats.', 1;
    IF @location_mode IS NULL OR @location_mode NOT IN ('Onsite', 'Online', 'Hybrid')
        THROW 50001, 'Location mode must be Onsite, Online or Hybrid.', 1;
    IF @mobility_type IS NULL OR @mobility_type NOT IN ('Exchange', 'Double Degree')
        THROW 50001, 'Mobility type must be Exchange or Double Degree.', 1;
    IF @sending_uni_id IS NULL AND @host_uni_id IS NULL
        THROW 50001, 'Choose at least one partner university (sending or host); the other side is GIU.', 1;
    IF @sending_uni_id = @host_uni_id
        THROW 50001, 'The sending and host universities must be different.', 1;
    IF (@sending_uni_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM PartnerUniversity WHERE uni_id = @sending_uni_id))
       OR (@host_uni_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM PartnerUniversity WHERE uni_id = @host_uni_id))
        THROW 50003, 'University not found. Choose universities from the list.', 1;
    IF @agreement_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM CooperationAgreement
                                                 WHERE agreement_id = @agreement_id AND agreement_type = 'Mobility' AND status = 'Active')
        THROW 50004, 'A mobility program can only be linked to an Active mobility agreement. Choose one or leave it empty.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Opportunity (title, description, app_open_date, app_close_date, capacity, location_mode, status, opp_type, agreement_id)
        VALUES (@title, @description, @app_open_date, @app_close_date, @capacity, @location_mode, 'Open', 'MobilityProgram', @agreement_id);
        SET @opp_id = SCOPE_IDENTITY();
        INSERT INTO MobilityProgram (opp_id, mobility_type, duration, sending_uni_id, host_uni_id)
        VALUES (@opp_id, @mobility_type, @duration, @sending_uni_id, @host_uni_id);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('Mobility program "', @title, '" was created with ID ', @opp_id, '.') AS Message, @opp_id AS NewId;
END;
GO

-- 3.3  Classify an opportunity under an academic field
CREATE OR ALTER PROCEDURE dbo.AddOpportunityField
    @opp_id   INT,
    @field_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50003, 'Opportunity not found. Choose an opportunity from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM Field WHERE field_id = @field_id)
        THROW 50003, 'Field not found. Choose a field from the list.', 1;
    IF EXISTS (SELECT 1 FROM OpportunityField WHERE opp_id = @opp_id AND field_id = @field_id)
        THROW 50002, 'The opportunity is already classified under this field.', 1;

    INSERT INTO OpportunityField (opp_id, field_id) VALUES (@opp_id, @field_id);
    SELECT 'Field added to the opportunity.' AS Message, @opp_id AS NewId;
END;
GO

-- 3.4  Add an eligible program to an opportunity
CREATE OR ALTER PROCEDURE dbo.AddEligibleProgram
    @opp_id     INT,
    @program_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50003, 'Opportunity not found. Choose an opportunity from the list.', 1;
    IF EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id AND status = 'Cancelled')
        THROW 50004, 'This opportunity was cancelled; its requirements can no longer be changed.', 1;
    IF NOT EXISTS (SELECT 1 FROM Program WHERE program_id = @program_id)
        THROW 50003, 'Program not found. Choose a program from the list.', 1;
    IF EXISTS (SELECT 1 FROM OpportunityEligibleProgram WHERE opp_id = @opp_id AND program_id = @program_id)
        THROW 50002, 'This program is already eligible for the opportunity.', 1;

    INSERT INTO OpportunityEligibleProgram (opp_id, program_id) VALUES (@opp_id, @program_id);
    SELECT CONCAT('Program "', (SELECT name FROM Program WHERE program_id = @program_id),
                  '" is now eligible for this opportunity.') AS Message, @opp_id AS NewId;
END;
GO

-- 3.5  Add a prerequisite course to an opportunity
CREATE OR ALTER PROCEDURE dbo.AddOpportunityPrerequisite
    @opp_id    INT,
    @course_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50003, 'Opportunity not found. Choose an opportunity from the list.', 1;
    IF EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id AND status = 'Cancelled')
        THROW 50004, 'This opportunity was cancelled; its requirements can no longer be changed.', 1;
    IF NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @course_id)
        THROW 50003, 'Course not found. Choose a course from the list.', 1;
    IF EXISTS (SELECT 1 FROM OpportunityPrerequisite WHERE opp_id = @opp_id AND course_id = @course_id)
        THROW 50002, 'This course is already a prerequisite of the opportunity.', 1;

    INSERT INTO OpportunityPrerequisite (opp_id, course_id) VALUES (@opp_id, @course_id);
    SELECT 'Prerequisite course added to the opportunity.' AS Message, @opp_id AS NewId;
END;
GO

-- 3.6  Add a required skill to an opportunity
CREATE OR ALTER PROCEDURE dbo.AddRequiredSkill
    @opp_id   INT,
    @skill_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50003, 'Opportunity not found. Choose an opportunity from the list.', 1;
    IF EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id AND status = 'Cancelled')
        THROW 50004, 'This opportunity was cancelled; its requirements can no longer be changed.', 1;
    IF NOT EXISTS (SELECT 1 FROM Skill WHERE skill_id = @skill_id)
        THROW 50003, 'Skill not found. Choose a skill from the list.', 1;
    IF EXISTS (SELECT 1 FROM OpportunityRequiredSkill WHERE opp_id = @opp_id AND skill_id = @skill_id)
        THROW 50002, 'This skill is already required by the opportunity.', 1;

    INSERT INTO OpportunityRequiredSkill (opp_id, skill_id) VALUES (@opp_id, @skill_id);
    SELECT 'Required skill added to the opportunity.' AS Message, @opp_id AS NewId;
END;
GO

-- 3.7  Add a language requirement to an opportunity
CREATE OR ALTER PROCEDURE dbo.AddLanguageRequirement
    @opp_id       INT,
    @language_req VARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50003, 'Opportunity not found. Choose an opportunity from the list.', 1;
    IF NULLIF(LTRIM(RTRIM(@language_req)), '') IS NULL
        THROW 50001, 'The language requirement is required (for example "German B1").', 1;
    IF EXISTS (SELECT 1 FROM OpportunityLanguageRequirement WHERE opp_id = @opp_id AND language_req = @language_req)
        THROW 50002, 'This language requirement is already recorded.', 1;

    INSERT INTO OpportunityLanguageRequirement (opp_id, language_req) VALUES (@opp_id, @language_req);
    SELECT 'Language requirement added to the opportunity.' AS Message, @opp_id AS NewId;
END;
GO

-- 3.8  Add a relevant date (e.g. arrival or start date) to an opportunity
CREATE OR ALTER PROCEDURE dbo.AddRelevantDate
    @opp_id        INT,
    @relevant_date DATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50003, 'Opportunity not found. Choose an opportunity from the list.', 1;
    IF @relevant_date IS NULL
        THROW 50001, 'The date is required.', 1;
    IF EXISTS (SELECT 1 FROM OpportunityRelevantDate WHERE opp_id = @opp_id AND relevant_date = @relevant_date)
        THROW 50002, 'This date is already recorded for the opportunity.', 1;

    INSERT INTO OpportunityRelevantDate (opp_id, relevant_date) VALUES (@opp_id, @relevant_date);
    SELECT 'Relevant date added to the opportunity.' AS Message, @opp_id AS NewId;
END;
GO

-- 3.9  Open, close or cancel an opportunity
CREATE OR ALTER PROCEDURE dbo.UpdateOpportunityStatus
    @opp_id INT,
    @status VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @old VARCHAR(30), @close DATE;
    SELECT @old = status, @close = app_close_date FROM Opportunity WHERE opp_id = @opp_id;

    IF @old IS NULL
        THROW 50003, 'Opportunity not found. Choose an opportunity from the list.', 1;
    IF @status IS NULL OR @status NOT IN ('Open', 'Closed', 'Cancelled')
        THROW 50001, 'Status must be Open, Closed or Cancelled.', 1;
    IF @old = @status
        THROW 50004, 'The opportunity already has this status. Choose a different status.', 1;
    IF @old = 'Cancelled'
        THROW 50004, 'A cancelled opportunity cannot be reopened. Create a new opportunity instead.', 1;
    IF @status = 'Open' AND @close < CAST(GETDATE() AS DATE)
        THROW 50004, 'The closing date has passed, so the opportunity cannot be reopened. Extend the closing date first.', 1;

    UPDATE Opportunity SET status = @status WHERE opp_id = @opp_id;
    SELECT CONCAT('Opportunity status changed from ', @old, ' to ', @status, '.') AS Message, @opp_id AS NewId;
END;
GO

-- 3.11  Schedule an interview for an application
CREATE OR ALTER PROCEDURE dbo.ScheduleInterview
    @app_id        INT,
    @date          DATE,
    @time          TIME,
    @location_mode VARCHAR(30),
    @interview_id  INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @status VARCHAR(20), @student INT, @title VARCHAR(200);
    SELECT @status = a.status, @student = a.student_id, @title = o.title
    FROM Application a JOIN Opportunity o ON o.opp_id = a.opp_id WHERE a.app_id = @app_id;

    IF @status IS NULL
        THROW 50003, 'Application not found. Choose an application from the list.', 1;
    IF @status <> 'Pending'
        THROW 50004, 'Interviews can only be scheduled for pending applications. This application was already decided or withdrawn.', 1;
    IF @date IS NULL OR @time IS NULL
        THROW 50001, 'The interview date and time are required.', 1;
    IF @date < CAST(GETDATE() AS DATE)
        THROW 50001, 'The interview date is in the past. Choose a date from today on.', 1;
    IF @location_mode IS NULL OR @location_mode NOT IN ('Onsite', 'Online', 'Hybrid')
        THROW 50001, 'Interview mode must be Onsite, Online or Hybrid.', 1;
    IF EXISTS (SELECT 1 FROM Interview WHERE app_id = @app_id AND interview_date = @date AND interview_time = @time)
        THROW 50002, 'An interview is already scheduled for this application at the same date and time.', 1;

    INSERT INTO Interview (app_id, interview_date, interview_time, location_mode)
    VALUES (@app_id, @date, @time, @location_mode);
    SET @interview_id = SCOPE_IDENTITY();

    INSERT INTO Notification (recipient_id, message, category, urgency)
    VALUES (@student, CONCAT('An interview for "', @title, '" was scheduled on ', CONVERT(VARCHAR(10), @date, 23),
                             ' at ', CONVERT(VARCHAR(5), @time, 108), ' (', @location_mode, ').'), 'Interview', 'High');

    SELECT CONCAT('Interview scheduled with ID ', @interview_id, '. The student has been notified.') AS Message, @interview_id AS NewId;
END;
GO

-- 3.12  Assign an interviewer to an interview
CREATE OR ALTER PROCEDURE dbo.AssignInterviewer
    @interview_id   INT,
    @interviewer_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @interviewer_person INT, @student INT;
    SELECT @interviewer_person = person_id FROM Interviewer WHERE interviewer_id = @interviewer_id;
    SELECT @student = a.student_id FROM Interview i JOIN Application a ON a.app_id = i.app_id WHERE i.interview_id = @interview_id;

    IF @student IS NULL
        THROW 50003, 'Interview not found. Choose an interview from the list.', 1;
    IF @interviewer_person IS NULL
        THROW 50003, 'Interviewer not found. Choose a registered interviewer.', 1;
    IF @interviewer_person = @student
        THROW 50004, 'A student cannot interview themselves.', 1;
    IF EXISTS (SELECT 1 FROM InterviewAssignment WHERE interview_id = @interview_id AND interviewer_id = @interviewer_id)
        THROW 50002, 'This interviewer is already assigned to the interview.', 1;

    INSERT INTO InterviewAssignment (interview_id, interviewer_id) VALUES (@interview_id, @interviewer_id);
    INSERT INTO Notification (recipient_id, message, category, urgency)
    VALUES (@interviewer_person, CONCAT('You were assigned to interview #', @interview_id, '.'), 'Interview', 'Normal');

    SELECT 'Interviewer assigned to the interview.' AS Message, @interview_id AS NewId;
END;
GO

-- 3.13  Accept or reject an application.
--       An acceptance is refused when the opportunity is full, when the student already
--       holds an accepted thesis (for thesis topics), or when the mobility agreement's
--       seat quota is used up. Reuses GetRemainingCapacity, HasAcceptedThesis,
--       GetAgreementSeatUsage and NotifyApplicationStatus.
CREATE OR ALTER PROCEDURE dbo.DecideApplication
    @app_id INT,
    @status VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @old VARCHAR(20), @opp_id INT, @student INT, @opp_status VARCHAR(30), @agreement INT, @msg NVARCHAR(400);
    SELECT @old = a.status, @opp_id = a.opp_id, @student = a.student_id,
           @opp_status = o.status, @agreement = o.agreement_id
    FROM Application a JOIN Opportunity o ON o.opp_id = a.opp_id
    WHERE a.app_id = @app_id;

    IF @old IS NULL
        THROW 50003, 'Application not found. Choose an application from the list.', 1;
    IF @status IS NULL OR @status NOT IN ('Accepted', 'Rejected')
        THROW 50001, 'The decision must be Accepted or Rejected.', 1;
    IF @old <> 'Pending'
    BEGIN
        SET @msg = CONCAT('This application is already ', @old, '. Only pending applications can be decided.');
        THROW 50004, @msg, 1;
    END;

    IF @status = 'Accepted'
    BEGIN
        IF @opp_status = 'Cancelled'
            THROW 50004, 'The opportunity was cancelled, so applications can no longer be accepted.', 1;
        IF dbo.GetRemainingCapacity(@opp_id) <= 0
            THROW 50004, 'The opportunity is full: all seats are already taken. Reject the application or increase the capacity.', 1;
        IF EXISTS (SELECT 1 FROM ThesisTopic WHERE opp_id = @opp_id) AND dbo.HasAcceptedThesis(@student) = 1
            THROW 50004, 'The student already holds an accepted thesis and cannot accept a second one. Reject this application instead.', 1;
        IF EXISTS (SELECT 1 FROM MobilityProgram WHERE opp_id = @opp_id)
           AND @agreement IS NOT NULL AND dbo.GetAgreementSeatUsage(@agreement) >= 100
            THROW 50004, 'The seat quota of the mobility agreement is used up. Ask the cooperation coordinator to extend the quota.', 1;
    END;

    UPDATE Application SET status = @status, decision_date = GETDATE() WHERE app_id = @app_id;

    EXEC dbo.NotifyApplicationStatus @app_id = @app_id;   -- tell the student

    SELECT CONCAT('Application #', @app_id, ' was ', LOWER(@status), '. The student has been notified.') AS Message, @app_id AS NewId;
END;
GO

-- 3.15  Create the participation record for an accepted application:
--       a StudentMobility for mobility programs, a ProgramParticipation otherwise
CREATE OR ALTER PROCEDURE dbo.CreateParticipation
    @app_id     INT,
    @start_date DATE,
    @end_date   DATE,
    @part_id    INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @status VARCHAR(20), @opp_id INT, @type VARCHAR(20);
    SELECT @status = status, @opp_id = opp_id FROM Application WHERE app_id = @app_id;

    IF @status IS NULL
        THROW 50003, 'Application not found. Choose an application from the list.', 1;
    IF @status <> 'Accepted'
        THROW 50004, 'A participation can only be created for an accepted application. Accept the application first.', 1;
    IF EXISTS (SELECT 1 FROM Participation WHERE app_id = @app_id)
        THROW 50002, 'A participation record already exists for this application.', 1;
    IF @start_date IS NULL OR @end_date IS NULL OR @end_date < @start_date
        THROW 50001, 'Enter a start date and an end date that is on or after the start date.', 1;

    SET @type = CASE WHEN EXISTS (SELECT 1 FROM MobilityProgram WHERE opp_id = @opp_id) THEN 'Mobility' ELSE 'Program' END;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Participation (app_id, part_type, start_date, end_date) VALUES (@app_id, @type, @start_date, @end_date);
        SET @part_id = SCOPE_IDENTITY();
        IF @type = 'Mobility'
            INSERT INTO StudentMobility (part_id) VALUES (@part_id);
        ELSE
            INSERT INTO ProgramParticipation (part_id) VALUES (@part_id);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT(@type, ' participation created with ID ', @part_id, '.') AS Message, @part_id AS NewId;
END;
GO

-- 3.16  Update the travel status of a student mobility (NULL keeps the current value)
CREATE OR ALTER PROCEDURE dbo.UpdateMobilityStatus
    @part_id           INT,
    @pre_travel_status VARCHAR(50),
    @during_status     VARCHAR(50),
    @post_status       VARCHAR(50),
    @final_outcome     VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM StudentMobility WHERE part_id = @part_id)
        THROW 50003, 'Student mobility not found. Choose a mobility participation.', 1;

    UPDATE StudentMobility
    SET pre_travel_status = ISNULL(NULLIF(@pre_travel_status, ''), pre_travel_status),
        during_status     = ISNULL(NULLIF(@during_status, ''), during_status),
        post_status       = ISNULL(NULLIF(@post_status, ''), post_status),
        final_outcome     = ISNULL(NULLIF(@final_outcome, ''), final_outcome)
    WHERE part_id = @part_id;

    SELECT 'Mobility status updated.' AS Message, @part_id AS NewId;
END;
GO

-- 3.17  Update the payment, visa and travel status of a program participation
CREATE OR ALTER PROCEDURE dbo.UpdateProgramParticipation
    @part_id        INT,
    @payment_status VARCHAR(30),
    @visa_status    VARCHAR(30),
    @travel_status  VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM ProgramParticipation WHERE part_id = @part_id)
        THROW 50003, 'Program participation not found. Choose a program participation.', 1;

    UPDATE ProgramParticipation
    SET payment_status = ISNULL(NULLIF(@payment_status, ''), payment_status),
        visa_status    = ISNULL(NULLIF(@visa_status, ''), visa_status),
        travel_status  = ISNULL(NULLIF(@travel_status, ''), travel_status)
    WHERE part_id = @part_id;

    SELECT 'Program participation updated.' AS Message, @part_id AS NewId;
END;
GO

-- 3.18  Record a course taken abroad and the GIU course it maps to
CREATE OR ALTER PROCEDURE dbo.RecordCourseEquivalency
    @part_id             INT,
    @host_course_title   VARCHAR(150),
    @host_credits        DECIMAL(4,1),
    @transferred_credits DECIMAL(4,1),
    @giu_course_id       INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM StudentMobility WHERE part_id = @part_id)
        THROW 50003, 'Student mobility not found. Course equivalencies are only recorded for mobilities.', 1;
    IF NULLIF(LTRIM(RTRIM(@host_course_title)), '') IS NULL
        THROW 50001, 'The host course title is required.', 1;
    IF @host_credits IS NULL OR @host_credits <= 0
        THROW 50001, 'Host credits must be a positive number.', 1;
    IF @transferred_credits IS NULL OR @transferred_credits < 0 OR @transferred_credits > @host_credits
        THROW 50001, 'Transferred credits must be between 0 and the host credits.', 1;
    IF NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @giu_course_id)
        THROW 50003, 'GIU course not found. Choose a course from the list.', 1;
    IF EXISTS (SELECT 1 FROM CourseEquivalency WHERE part_id = @part_id AND host_course_title = @host_course_title)
        THROW 50002, 'This host course is already recorded for the mobility.', 1;

    INSERT INTO CourseEquivalency (part_id, host_course_title, host_credits, transferred_credits, giu_course_id)
    VALUES (@part_id, @host_course_title, @host_credits, @transferred_credits, @giu_course_id);
    SELECT 'Course equivalency recorded and waiting for approval.' AS Message, @part_id AS NewId;
END;
GO

-- 3.19  Approve or reject a course equivalency
CREATE OR ALTER PROCEDURE dbo.DecideCourseEquivalency
    @part_id           INT,
    @host_course_title VARCHAR(150),
    @approval_status   VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @old VARCHAR(30);
    SELECT @old = approval_status FROM CourseEquivalency WHERE part_id = @part_id AND host_course_title = @host_course_title;

    IF @old IS NULL
        THROW 50003, 'Course equivalency not found. Check the mobility and the host course title.', 1;
    IF @approval_status IS NULL OR @approval_status NOT IN ('Approved', 'Rejected')
        THROW 50001, 'The decision must be Approved or Rejected.', 1;
    IF @old <> 'Pending'
        THROW 50004, 'This course equivalency was already decided.', 1;

    UPDATE CourseEquivalency SET approval_status = @approval_status
    WHERE part_id = @part_id AND host_course_title = @host_course_title;
    SELECT CONCAT('Course equivalency ', LOWER(@approval_status), '.') AS Message, @part_id AS NewId;
END;
GO

-- 3.21  Link a funding opportunity to a student mobility it supports
CREATE OR ALTER PROCEDURE dbo.LinkFundingToMobility
    @fund_id INT,
    @part_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM FundingOpportunity WHERE fund_id = @fund_id)
        THROW 50003, 'Funding opportunity not found. Choose one from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM StudentMobility WHERE part_id = @part_id)
        THROW 50003, 'Student mobility not found. Funding can only be linked to a mobility.', 1;
    IF EXISTS (SELECT 1 FROM FundingOpportunity WHERE fund_id = @fund_id AND status <> 'Open')
        THROW 50004, 'This funding opportunity is closed. Choose an open funding opportunity.', 1;
    IF EXISTS (SELECT 1 FROM MobilityFunding WHERE fund_id = @fund_id AND part_id = @part_id)
        THROW 50002, 'This funding is already linked to the mobility.', 1;

    INSERT INTO MobilityFunding (fund_id, part_id) VALUES (@fund_id, @part_id);
    SELECT 'Funding linked to the mobility.' AS Message, @part_id AS NewId;
END;
GO

-- 3.24  Remind eligible students (who have not applied) of open opportunities closing within @days_ahead days
CREATE OR ALTER PROCEDURE dbo.NotifyUpcomingDeadlines
    @days_ahead INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @today DATE = CAST(GETDATE() AS DATE), @count INT;
    IF @days_ahead IS NULL OR @days_ahead < 0
        THROW 50001, 'The number of days must be zero or more.', 1;

    INSERT INTO Notification (recipient_id, message, category, urgency)
    SELECT s.person_id,
           CONCAT('Reminder: applications for "', o.title, '" close on ', CONVERT(VARCHAR(10), o.app_close_date, 23), '.'),
           'Deadline', 'High'
    FROM Opportunity o
    CROSS JOIN Student s
    JOIN Person p ON p.person_id = s.person_id
    WHERE o.status = 'Open'
      AND o.app_open_date <= @today
      AND o.app_close_date BETWEEN @today AND DATEADD(DAY, @days_ahead, @today)
      AND p.account_status = 'Active'
      AND dbo.CheckEligibility(s.person_id, o.opp_id) = 1
      AND NOT EXISTS (SELECT 1 FROM Application a WHERE a.student_id = s.person_id AND a.opp_id = o.opp_id);
    SET @count = @@ROWCOUNT;

    SELECT CONCAT(@count, ' deadline reminder(s) sent.') AS Message, @count AS NewId;
END;
GO

/* ---------------------------------------------------------------------------
   SECTION 4 - GIU ACADEMIC
   --------------------------------------------------------------------------- */

-- 4.1  Declare a research interest
CREATE OR ALTER PROCEDURE dbo.DeclareResearchInterest
    @academic_id INT,
    @area_id     INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM GIUAcademic WHERE person_id = @academic_id)
        THROW 50003, 'GIU academic not found.', 1;
    IF NOT EXISTS (SELECT 1 FROM ResearchArea WHERE area_id = @area_id)
        THROW 50003, 'Research area not found. Choose an area from the list.', 1;
    IF EXISTS (SELECT 1 FROM AcademicResearchInterest WHERE academic_id = @academic_id AND area_id = @area_id)
        THROW 50002, 'This research area is already one of your interests.', 1;

    INSERT INTO AcademicResearchInterest (academic_id, area_id) VALUES (@academic_id, @area_id);
    SELECT 'Research interest added.' AS Message, @area_id AS NewId;
END;
GO

-- 4.2  Remove a research interest
CREATE OR ALTER PROCEDURE dbo.RemoveResearchInterest
    @academic_id INT,
    @area_id     INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM AcademicResearchInterest WHERE academic_id = @academic_id AND area_id = @area_id)
        THROW 50003, 'This research area is not one of your interests, so it cannot be removed.', 1;

    DELETE FROM AcademicResearchInterest WHERE academic_id = @academic_id AND area_id = @area_id;
    SELECT 'Research interest removed.' AS Message, @area_id AS NewId;
END;
GO

-- 4.8  Record the outcome of an interview
CREATE OR ALTER PROCEDURE dbo.EvaluateInterview
    @interview_id INT,
    @outcome      VARCHAR(50),
    @notes        VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @date DATE;
    SELECT @date = interview_date FROM Interview WHERE interview_id = @interview_id;

    IF @date IS NULL
        THROW 50003, 'Interview not found. Choose an interview from the list.', 1;
    IF @date > CAST(GETDATE() AS DATE)
        THROW 50004, 'This interview has not taken place yet. Record the outcome after the interview date.', 1;
    IF @outcome IS NULL OR @outcome NOT IN ('Passed', 'Failed', 'No Show', 'On Hold')
        THROW 50001, 'Outcome must be Passed, Failed, No Show or On Hold.', 1;

    UPDATE Interview SET outcome = @outcome, notes = @notes WHERE interview_id = @interview_id;
    SELECT 'Interview outcome recorded.' AS Message, @interview_id AS NewId;
END;
GO

-- 4.9  Create a research project and register the academic as principal investigator
CREATE OR ALTER PROCEDURE dbo.CreateResearchProject
    @title            VARCHAR(200),
    @description      VARCHAR(1000),
    @start_date       DATE,
    @end_date         DATE,
    @res_agreement_id INT,
    @academic_id      INT,
    @project_id       INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM GIUAcademic WHERE person_id = @academic_id)
        THROW 50004, 'Only GIU academics can create research projects.', 1;
    IF NULLIF(LTRIM(RTRIM(@title)), '') IS NULL
        THROW 50001, 'The project title is required.', 1;
    IF @start_date IS NULL OR @end_date IS NULL OR @end_date <= @start_date
        THROW 50001, 'Enter a start date and an end date that is after the start date.', 1;
    IF @res_agreement_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM ResearchAgreement WHERE agreement_id = @res_agreement_id)
        THROW 50003, 'Research agreement not found. Choose a research agreement or leave it empty.', 1;
    IF @res_agreement_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM CooperationAgreement WHERE agreement_id = @res_agreement_id AND status = 'Active')
        THROW 50004, 'The research agreement is not Active. Choose an active agreement or leave it empty.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO ResearchProject (title, description, start_date, end_date, status, res_agreement_id, pi_id)
        VALUES (@title, @description, @start_date, @end_date,
                CASE WHEN @start_date > CAST(GETDATE() AS DATE) THEN 'Planned' ELSE 'Active' END,
                @res_agreement_id, @academic_id);
        SET @project_id = SCOPE_IDENTITY();
        INSERT INTO ProjectGIUParticipant (project_id, academic_id, role) VALUES (@project_id, @academic_id, 'Principal Investigator');
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('Research project "', @title, '" was created with ID ', @project_id,
                  '. You are its principal investigator.') AS Message, @project_id AS NewId;
END;
GO

-- 4.10  Add a research area to a project
CREATE OR ALTER PROCEDURE dbo.AddProjectArea
    @project_id INT,
    @area_id    INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM ResearchProject WHERE project_id = @project_id)
        THROW 50003, 'Research project not found.', 1;
    IF NOT EXISTS (SELECT 1 FROM ResearchArea WHERE area_id = @area_id)
        THROW 50003, 'Research area not found. Choose an area from the list.', 1;
    IF EXISTS (SELECT 1 FROM ProjectArea WHERE project_id = @project_id AND area_id = @area_id)
        THROW 50002, 'The project already covers this research area.', 1;

    INSERT INTO ProjectArea (project_id, area_id) VALUES (@project_id, @area_id);
    SELECT 'Research area added to the project.' AS Message, @project_id AS NewId;
END;
GO

-- 4.11  Add a GIU academic to a project with a role
CREATE OR ALTER PROCEDURE dbo.AddGIUParticipant
    @academic_id INT,
    @project_id  INT,
    @role        VARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM GIUAcademic WHERE person_id = @academic_id)
        THROW 50003, 'GIU academic not found. Choose an academic from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM ResearchProject WHERE project_id = @project_id)
        THROW 50003, 'Research project not found.', 1;
    IF EXISTS (SELECT 1 FROM ResearchProject WHERE project_id = @project_id AND status IN ('Completed', 'Cancelled'))
        THROW 50004, 'Participants cannot be added to a completed or cancelled project.', 1;
    IF NULLIF(LTRIM(RTRIM(@role)), '') IS NULL
        THROW 50001, 'The role in the project is required (for example Researcher).', 1;
    IF EXISTS (SELECT 1 FROM ProjectGIUParticipant WHERE project_id = @project_id AND academic_id = @academic_id)
        THROW 50002, 'This academic already takes part in the project.', 1;

    INSERT INTO ProjectGIUParticipant (project_id, academic_id, role) VALUES (@project_id, @academic_id, @role);
    SELECT 'GIU academic added to the project.' AS Message, @project_id AS NewId;
END;
GO

-- 4.12  Add a key deadline to a project
CREATE OR ALTER PROCEDURE dbo.AddProjectDeadline
    @project_id INT,
    @deadline   DATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @start DATE, @end DATE;
    SELECT @start = start_date, @end = end_date FROM ResearchProject WHERE project_id = @project_id;

    IF @start IS NULL
        THROW 50003, 'Research project not found.', 1;
    IF @deadline IS NULL OR @deadline NOT BETWEEN @start AND @end
        THROW 50001, 'The deadline must lie between the project start and end dates.', 1;
    IF EXISTS (SELECT 1 FROM ProjectDeadline WHERE project_id = @project_id AND deadline = @deadline)
        THROW 50002, 'This deadline is already recorded.', 1;

    INSERT INTO ProjectDeadline (project_id, deadline) VALUES (@project_id, @deadline);
    SELECT 'Project deadline added.' AS Message, @project_id AS NewId;
END;
GO

-- 4.13  Record a research output of a project
CREATE OR ALTER PROCEDURE dbo.RecordResearchOutput
    @project_id INT,
    @type       VARCHAR(30),
    @title      VARCHAR(200),
    @date       DATE,
    @reference  VARCHAR(200),
    @status     VARCHAR(30),
    @output_id  INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @status = ISNULL(NULLIF(@status, ''), 'Planned');
    IF NOT EXISTS (SELECT 1 FROM ResearchProject WHERE project_id = @project_id)
        THROW 50003, 'Research project not found.', 1;
    IF @type IS NULL OR @type NOT IN ('Publication', 'Deliverable', 'Dataset', 'Report')
        THROW 50001, 'Output type must be Publication, Deliverable, Dataset or Report.', 1;
    IF NULLIF(LTRIM(RTRIM(@title)), '') IS NULL OR @date IS NULL
        THROW 50001, 'The output title and date are required.', 1;
    IF @status NOT IN ('Planned', 'In Progress', 'Submitted', 'Accepted', 'Published')
        THROW 50001, 'Status must be Planned, In Progress, Submitted, Accepted or Published.', 1;

    INSERT INTO ResearchOutput (project_id, type, title, output_date, reference, status)
    VALUES (@project_id, @type, @title, @date, @reference, @status);
    SET @output_id = SCOPE_IDENTITY();
    SELECT CONCAT('Research output recorded with ID ', @output_id, '.') AS Message, @output_id AS NewId;
END;
GO

-- 4.14  Link a project to a funding opportunity it targets
CREATE OR ALTER PROCEDURE dbo.LinkProjectToFunding
    @project_id INT,
    @fund_id    INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM ResearchProject WHERE project_id = @project_id)
        THROW 50003, 'Research project not found.', 1;
    IF NOT EXISTS (SELECT 1 FROM FundingOpportunity WHERE fund_id = @fund_id)
        THROW 50003, 'Funding opportunity not found.', 1;
    IF EXISTS (SELECT 1 FROM ProjectFunding WHERE project_id = @project_id AND fund_id = @fund_id)
        THROW 50002, 'The project is already linked to this funding opportunity.', 1;

    INSERT INTO ProjectFunding (project_id, fund_id) VALUES (@project_id, @fund_id);
    SELECT 'Project linked to the funding opportunity.' AS Message, @project_id AS NewId;
END;
GO

/* ---------------------------------------------------------------------------
   SECTION 5 - PARTNER PROFESSOR
   --------------------------------------------------------------------------- */

-- 5.1  Declare a research interest
CREATE OR ALTER PROCEDURE dbo.DeclarePartnerInterest
    @partner_prof_id INT,
    @area_id         INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM PartnerProfessor WHERE person_id = @partner_prof_id)
        THROW 50003, 'Partner professor not found.', 1;
    IF NOT EXISTS (SELECT 1 FROM ResearchArea WHERE area_id = @area_id)
        THROW 50003, 'Research area not found. Choose an area from the list.', 1;
    IF EXISTS (SELECT 1 FROM PartnerResearchInterest WHERE partner_prof_id = @partner_prof_id AND area_id = @area_id)
        THROW 50002, 'This research area is already one of your interests.', 1;

    INSERT INTO PartnerResearchInterest (partner_prof_id, area_id) VALUES (@partner_prof_id, @area_id);
    SELECT 'Research interest added.' AS Message, @area_id AS NewId;
END;
GO

-- 5.3  Accept to co-supervise a thesis topic
CREATE OR ALTER PROCEDURE dbo.AcceptCoSupervision
    @opp_id           INT,
    @co_supervisor_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @current INT, @supervisor INT, @title VARCHAR(200);
    IF NOT EXISTS (SELECT 1 FROM ThesisTopic WHERE opp_id = @opp_id)
        THROW 50003, 'Thesis topic not found. Choose a topic from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM PartnerProfessor WHERE person_id = @co_supervisor_id)
        THROW 50004, 'Only partner professors can co-supervise thesis topics.', 1;

    SELECT @current = t.co_supervisor_id, @supervisor = t.supervisor_id, @title = o.title
    FROM ThesisTopic t JOIN Opportunity o ON o.opp_id = t.opp_id WHERE t.opp_id = @opp_id;

    IF @current = @co_supervisor_id
        THROW 50002, 'You already co-supervise this topic.', 1;
    IF @current IS NOT NULL
        THROW 50004, 'This topic already has a partner co-supervisor. Choose another topic.', 1;
    IF EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id AND status = 'Cancelled')
        THROW 50004, 'This thesis topic was cancelled.', 1;

    UPDATE ThesisTopic SET co_supervisor_id = @co_supervisor_id WHERE opp_id = @opp_id;
    INSERT INTO Notification (recipient_id, message, category, urgency)
    VALUES (@supervisor, CONCAT((SELECT full_name FROM Person WHERE person_id = @co_supervisor_id),
                                ' accepted to co-supervise "', @title, '".'), 'Research', 'Normal');

    SELECT 'You are now the co-supervisor of this thesis topic.' AS Message, @opp_id AS NewId;
END;
GO

-- 5.5  Request a visit to GIU under an agreement (the agreement's coordinator becomes the visit coordinator)
CREATE OR ALTER PROCEDURE dbo.RequestVisit
    @partner_prof_id INT,
    @agreement_id    INT,
    @host_faculty_id INT,
    @start_date      DATE,
    @end_date        DATE,
    @purpose         VARCHAR(300),
    @visit_id        INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @agr_status VARCHAR(30), @agr_uni INT, @coordinator INT, @agr_start DATE, @agr_end DATE, @prof_uni INT;

    SELECT @prof_uni = pd.partner_uni_id
    FROM PartnerProfessor pp JOIN PartnerDepartment pd ON pd.pdept_id = pp.pdept_id
    WHERE pp.person_id = @partner_prof_id;

    SELECT @agr_status = status, @agr_uni = partner_uni_id, @coordinator = coordinator_id,
           @agr_start = start_date, @agr_end = end_date
    FROM CooperationAgreement WHERE agreement_id = @agreement_id;

    IF @prof_uni IS NULL
        THROW 50003, 'Partner professor not found.', 1;
    IF @agr_status IS NULL
        THROW 50003, 'Agreement not found. Choose an agreement from the list.', 1;
    IF @agr_status <> 'Active'
        THROW 50004, 'Visits can only be requested under an Active agreement.', 1;
    IF @agr_uni <> @prof_uni
        THROW 50004, 'This agreement is not with your university. Choose an agreement of your university.', 1;
    IF NOT EXISTS (SELECT 1 FROM Faculty WHERE faculty_id = @host_faculty_id)
        THROW 50003, 'Host faculty not found. Choose a faculty from the list.', 1;
    IF @start_date IS NULL OR @end_date IS NULL OR @end_date < @start_date
        THROW 50001, 'Enter a start date and an end date that is on or after the start date.', 1;
    IF @start_date < CAST(GETDATE() AS DATE)
        THROW 50001, 'The visit cannot start in the past. Choose a start date from today on.', 1;
    IF @start_date < @agr_start OR @end_date > @agr_end
        THROW 50004, 'The visit must take place while the agreement is valid. Choose dates inside the agreement period.', 1;
    IF EXISTS (SELECT 1 FROM ProfessorVisit
               WHERE partner_prof_id = @partner_prof_id AND status <> 'Cancelled'
                 AND start_date <= @end_date AND end_date >= @start_date)
        THROW 50004, 'You already have a visit in this period. Choose other dates.', 1;

    INSERT INTO ProfessorVisit (partner_prof_id, host_faculty_id, coordinator_id, agreement_id, start_date, end_date, purpose, status)
    VALUES (@partner_prof_id, @host_faculty_id, @coordinator, @agreement_id, @start_date, @end_date, @purpose, 'Requested');
    SET @visit_id = SCOPE_IDENTITY();

    INSERT INTO Notification (recipient_id, message, category, urgency)
    VALUES (@coordinator, CONCAT((SELECT full_name FROM Person WHERE person_id = @partner_prof_id),
                                 ' requested a visit (#', @visit_id, ') from ', CONVERT(VARCHAR(10), @start_date, 23),
                                 ' to ', CONVERT(VARCHAR(10), @end_date, 23), '.'), 'Visit', 'Normal');

    SELECT CONCAT('Visit request #', @visit_id, ' was sent to the agreement coordinator.') AS Message, @visit_id AS NewId;
END;
GO

-- 5.7  Join a research project with a role
CREATE OR ALTER PROCEDURE dbo.JoinResearchProject
    @partner_prof_id INT,
    @project_id      INT,
    @role            VARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @status VARCHAR(30), @pi INT, @title VARCHAR(200);
    SELECT @status = status, @pi = pi_id, @title = title FROM ResearchProject WHERE project_id = @project_id;

    IF NOT EXISTS (SELECT 1 FROM PartnerProfessor WHERE person_id = @partner_prof_id)
        THROW 50003, 'Partner professor not found.', 1;
    IF @status IS NULL
        THROW 50003, 'Research project not found. Choose a project from the list.', 1;
    IF @status IN ('Completed', 'Cancelled')
        THROW 50004, 'You cannot join a completed or cancelled project. Choose an active or planned project.', 1;
    IF NULLIF(LTRIM(RTRIM(@role)), '') IS NULL
        THROW 50001, 'Your role in the project is required (for example Co-Investigator).', 1;
    IF EXISTS (SELECT 1 FROM ProjectPartnerParticipant WHERE project_id = @project_id AND partner_prof_id = @partner_prof_id)
        THROW 50002, 'You already take part in this project.', 1;

    INSERT INTO ProjectPartnerParticipant (project_id, partner_prof_id, role) VALUES (@project_id, @partner_prof_id, @role);
    INSERT INTO Notification (recipient_id, message, category, urgency)
    VALUES (@pi, CONCAT((SELECT full_name FROM Person WHERE person_id = @partner_prof_id),
                        ' joined your project "', @title, '" as ', @role, '.'), 'Research', 'Normal');

    SELECT CONCAT('You joined "', @title, '" as ', @role, '.') AS Message, @project_id AS NewId;
END;
GO

/* ---------------------------------------------------------------------------
   SECTION 6 - COMPANY REPRESENTATIVE
   --------------------------------------------------------------------------- */

-- 6.1  Update company details
CREATE OR ALTER PROCEDURE dbo.UpdateCompanyProfile
    @person_id    INT,
    @company_name VARCHAR(150),
    @sector       VARCHAR(100),
    @position     VARCHAR(100),
    @location     VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM CompanyRepresentative WHERE person_id = @person_id)
        THROW 50003, 'Company representative not found.', 1;
    IF NULLIF(LTRIM(RTRIM(@company_name)), '') IS NULL
        THROW 50001, 'Company name is required.', 1;

    UPDATE CompanyRepresentative
    SET company_name = @company_name, sector = @sector, position = @position, location = @location
    WHERE person_id = @person_id;
    SELECT 'Company details updated.' AS Message, @person_id AS NewId;
END;
GO

-- 6.2  Offer an existing general opportunity as an industry placement
CREATE OR ALTER PROCEDURE dbo.OfferPlacement
    @opp_id            INT,
    @offered_by_rep_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @type VARCHAR(30), @status VARCHAR(30), @found BIT = 0;
    SELECT @type = opp_type, @status = status, @found = 1 FROM Opportunity WHERE opp_id = @opp_id;

    IF @found = 0
        THROW 50003, 'Opportunity not found. Choose an opportunity from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM CompanyRepresentative WHERE person_id = @offered_by_rep_id)
        THROW 50004, 'Only company representatives can offer placements.', 1;
    IF EXISTS (SELECT 1 FROM IndustryPlacement WHERE opp_id = @opp_id)
        THROW 50002, 'This opportunity is already offered as an industry placement.', 1;
    IF @type IS NOT NULL
        THROW 50004, 'This opportunity is already a short program, mobility program or thesis topic and cannot become a placement.', 1;
    IF @status = 'Cancelled'
        THROW 50004, 'This opportunity was cancelled.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO IndustryPlacement (opp_id, offered_by_rep_id) VALUES (@opp_id, @offered_by_rep_id);
        UPDATE Opportunity SET opp_type = 'IndustryPlacement' WHERE opp_id = @opp_id;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT 'The opportunity is now offered as your industry placement.' AS Message, @opp_id AS NewId;
END;
GO

-- 6.6  Close one of my placements to new applications
CREATE OR ALTER PROCEDURE dbo.ClosePlacement
    @opp_id            INT,
    @offered_by_rep_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @status VARCHAR(30);
    IF NOT EXISTS (SELECT 1 FROM IndustryPlacement WHERE opp_id = @opp_id AND offered_by_rep_id = @offered_by_rep_id)
        THROW 50004, 'This placement does not exist or is not offered by you.', 1;
    SELECT @status = status FROM Opportunity WHERE opp_id = @opp_id;
    IF @status <> 'Open'
        THROW 50004, 'The placement is not open, so it cannot be closed.', 1;

    UPDATE Opportunity SET status = 'Closed' WHERE opp_id = @opp_id;
    SELECT 'Placement closed to new applications.' AS Message, @opp_id AS NewId;
END;
GO

/* ---------------------------------------------------------------------------
   SECTION 7 - TOPIC PROVIDER
   --------------------------------------------------------------------------- */

-- 7.1  Submit a new thesis topic with its supervisor and an optional partner co-supervisor
CREATE OR ALTER PROCEDURE dbo.SubmitThesisTopic
    @provider_id        INT,
    @title              VARCHAR(200),
    @description        VARCHAR(1000),
    @app_open_date      DATE,
    @app_close_date     DATE,
    @capacity           INT,
    @location_mode      VARCHAR(30),
    @agreement_id       INT,
    @expected_outcomes  VARCHAR(500),
    @funding_info       VARCHAR(300),
    @travel_info        VARCHAR(300),
    @accommodation_info VARCHAR(300),
    @supervisor_id      INT,
    @co_supervisor_id   INT,
    @opp_id             INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM TopicProvider WHERE person_id = @provider_id)
        THROW 50004, 'You are not registered as a topic provider. Ask a system admin to register you.', 1;
    IF NULLIF(LTRIM(RTRIM(@title)), '') IS NULL
        THROW 50001, 'The topic title is required.', 1;
    IF @app_open_date IS NULL OR @app_close_date IS NULL
        THROW 50001, 'The application opening and closing dates are required.', 1;
    IF @app_close_date < @app_open_date
        THROW 50001, 'The closing date must be on or after the opening date. Correct the dates.', 1;
    IF @app_close_date < CAST(GETDATE() AS DATE)
        THROW 50001, 'The closing date is in the past. Choose a closing date from today on.', 1;
    IF @capacity IS NULL OR @capacity <= 0
        THROW 50001, 'Capacity must be a positive number of students.', 1;
    IF @location_mode IS NULL OR @location_mode NOT IN ('Onsite', 'Online', 'Hybrid')
        THROW 50001, 'Location mode must be Onsite, Online or Hybrid.', 1;
    IF NOT EXISTS (SELECT 1 FROM GIUAcademic WHERE person_id = @supervisor_id)
        THROW 50004, 'The supervisor must be a GIU academic. Choose a supervisor from the list.', 1;
    IF @co_supervisor_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM PartnerProfessor WHERE person_id = @co_supervisor_id)
        THROW 50004, 'The co-supervisor must be a partner professor. Choose one from the list or leave it empty.', 1;
    IF @agreement_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM CooperationAgreement WHERE agreement_id = @agreement_id AND status = 'Active')
        THROW 50004, 'The selected agreement does not exist or is not Active. Choose an active agreement or leave it empty.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Opportunity (title, description, app_open_date, app_close_date, capacity, location_mode, status, opp_type, agreement_id)
        VALUES (@title, @description, @app_open_date, @app_close_date, @capacity, @location_mode, 'Open', 'ThesisTopic', @agreement_id);
        SET @opp_id = SCOPE_IDENTITY();
        INSERT INTO ThesisTopic (opp_id, provider_id, expected_outcomes, funding_info, travel_info, accommodation_info, supervisor_id, co_supervisor_id)
        VALUES (@opp_id, @provider_id, @expected_outcomes, @funding_info, @travel_info, @accommodation_info, @supervisor_id, @co_supervisor_id);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT CONCAT('Thesis topic "', @title, '" was submitted with ID ', @opp_id, '.') AS Message, @opp_id AS NewId;
END;
GO

-- 7.2  Classify a thesis topic under a research area
CREATE OR ALTER PROCEDURE dbo.AddThesisArea
    @opp_id  INT,
    @area_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM ThesisTopic WHERE opp_id = @opp_id)
        THROW 50003, 'Thesis topic not found. Choose a topic from the list.', 1;
    IF NOT EXISTS (SELECT 1 FROM ResearchArea WHERE area_id = @area_id)
        THROW 50003, 'Research area not found. Choose an area from the list.', 1;
    IF EXISTS (SELECT 1 FROM ThesisArea WHERE opp_id = @opp_id AND area_id = @area_id)
        THROW 50002, 'The topic is already classified under this research area.', 1;

    INSERT INTO ThesisArea (opp_id, area_id) VALUES (@opp_id, @area_id);
    SELECT 'Research area added to the thesis topic.' AS Message, @opp_id AS NewId;
END;
GO

-- 7.3  Update the description, capacity or closing date of a thesis topic (NULL keeps the current value)
CREATE OR ALTER PROCEDURE dbo.UpdateThesisTopic
    @opp_id         INT,
    @description    VARCHAR(1000),
    @capacity       INT,
    @app_close_date DATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @open DATE, @accepted INT;
    IF NOT EXISTS (SELECT 1 FROM ThesisTopic WHERE opp_id = @opp_id)
        THROW 50003, 'Thesis topic not found. Choose a topic from the list.', 1;

    SELECT @open = app_open_date FROM Opportunity WHERE opp_id = @opp_id;
    SELECT @accepted = COUNT(*) FROM Application WHERE opp_id = @opp_id AND status = 'Accepted';

    IF @capacity IS NOT NULL AND @capacity <= 0
        THROW 50001, 'Capacity must be a positive number.', 1;
    IF @capacity IS NOT NULL AND @capacity < @accepted
        THROW 50004, 'The capacity cannot be lower than the number of students already accepted.', 1;
    IF @app_close_date IS NOT NULL AND @app_close_date < @open
        THROW 50001, 'The closing date cannot be before the opening date.', 1;

    UPDATE Opportunity
    SET description    = ISNULL(@description, description),
        capacity       = ISNULL(@capacity, capacity),
        app_close_date = ISNULL(@app_close_date, app_close_date)
    WHERE opp_id = @opp_id;
    SELECT 'Thesis topic updated.' AS Message, @opp_id AS NewId;
END;
GO

/* ---------------------------------------------------------------------------
   SECTION 8 - STUDENT
   --------------------------------------------------------------------------- */

-- 8.3  Update current semester, language level and CV
CREATE OR ALTER PROCEDURE dbo.UpdateStudentProfile
    @person_id        INT,
    @current_semester INT,
    @language_level   VARCHAR(30),
    @cv               VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @person_id)
        THROW 50003, 'Student not found.', 1;
    IF @current_semester IS NULL OR @current_semester NOT BETWEEN 1 AND 14
        THROW 50001, 'Current semester must be between 1 and 14.', 1;
    IF @language_level IS NOT NULL AND @language_level NOT IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2', 'Native')
        THROW 50001, 'Language level must be one of A1, A2, B1, B2, C1, C2 or Native.', 1;

    UPDATE Student
    SET current_semester = @current_semester, language_level = @language_level, cv = @cv
    WHERE person_id = @person_id;
    SELECT 'Your profile was updated.' AS Message, @person_id AS NewId;
END;
GO

-- 8.4  Add a personal interest
CREATE OR ALTER PROCEDURE dbo.AddInterest
    @person_id INT,
    @interest  VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @person_id)
        THROW 50003, 'Student not found.', 1;
    IF NULLIF(LTRIM(RTRIM(@interest)), '') IS NULL
        THROW 50001, 'The interest is required.', 1;
    IF EXISTS (SELECT 1 FROM StudentInterest WHERE student_id = @person_id AND interest = @interest)
        THROW 50002, 'This interest is already in your profile.', 1;

    INSERT INTO StudentInterest (student_id, interest) VALUES (@person_id, @interest);
    SELECT 'Interest added.' AS Message, @person_id AS NewId;
END;
GO

-- 8.5  Record a completed course (its own prerequisites must already be completed)
CREATE OR ALTER PROCEDURE dbo.AddCompletedCourse
    @student_id INT,
    @course_id  INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @missing VARCHAR(500), @msg NVARCHAR(700);
    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @student_id)
        THROW 50003, 'Student not found.', 1;
    IF NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @course_id)
        THROW 50003, 'Course not found. Choose a course from the list.', 1;
    IF EXISTS (SELECT 1 FROM StudentCompletedCourse WHERE student_id = @student_id AND course_id = @course_id)
        THROW 50002, 'This course is already recorded as completed.', 1;

    SELECT @missing = STRING_AGG(c.code, ', ')
    FROM Prerequisite p
    JOIN Course c ON c.course_id = p.prereq_course_id
    WHERE p.course_id = @course_id
      AND NOT EXISTS (SELECT 1 FROM StudentCompletedCourse sc
                      WHERE sc.student_id = @student_id AND sc.course_id = p.prereq_course_id);
    IF @missing IS NOT NULL
    BEGIN
        SET @msg = CONCAT('You must first record its prerequisite course(s): ', @missing, '.');
        THROW 50004, @msg, 1;
    END;

    INSERT INTO StudentCompletedCourse (student_id, course_id) VALUES (@student_id, @course_id);
    SELECT CONCAT('Course ', (SELECT code FROM Course WHERE course_id = @course_id), ' recorded as completed.') AS Message,
           @course_id AS NewId;
END;
GO

-- 8.6  Record a skill
CREATE OR ALTER PROCEDURE dbo.AddMySkill
    @student_id INT,
    @skill_id   INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @student_id)
        THROW 50003, 'Student not found.', 1;
    IF NOT EXISTS (SELECT 1 FROM Skill WHERE skill_id = @skill_id)
        THROW 50003, 'Skill not found. Choose a skill from the list.', 1;
    IF EXISTS (SELECT 1 FROM StudentSkill WHERE student_id = @student_id AND skill_id = @skill_id)
        THROW 50002, 'This skill is already in your profile.', 1;

    INSERT INTO StudentSkill (student_id, skill_id) VALUES (@student_id, @skill_id);
    SELECT CONCAT('Skill "', (SELECT name FROM Skill WHERE skill_id = @skill_id), '" added to your profile.') AS Message,
           @skill_id AS NewId;
END;
GO

-- 8.12  Apply to an opportunity: only while it is open, if eligible, not applied before,
--       seats left, and at most one accepted thesis. Reuses CheckEligibility,
--       GetRemainingCapacity and HasAcceptedThesis.
CREATE OR ALTER PROCEDURE dbo.SubmitApplication
    @student_id INT,
    @opp_id     INT,
    @info       VARCHAR(500),
    @app_id     INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @status VARCHAR(30), @open DATE, @close DATE, @title VARCHAR(200), @msg NVARCHAR(400);
    DECLARE @today DATE = CAST(GETDATE() AS DATE);
    SELECT @status = status, @open = app_open_date, @close = app_close_date, @title = title
    FROM Opportunity WHERE opp_id = @opp_id;

    IF NOT EXISTS (SELECT 1 FROM Student s JOIN Person p ON p.person_id = s.person_id
                   WHERE s.person_id = @student_id AND p.account_status = 'Active')
        THROW 50004, 'Only students with an active account can apply.', 1;
    IF @status IS NULL
        THROW 50003, 'Opportunity not found. Choose an opportunity from the list.', 1;
    IF @status <> 'Open' OR @today NOT BETWEEN @open AND @close
    BEGIN
        SET @msg = CONCAT('Applications for this opportunity are not open (status ', @status, ', open from ',
                          CONVERT(VARCHAR(10), @open, 23), ' to ', CONVERT(VARCHAR(10), @close, 23), '). Choose an open opportunity.');
        THROW 50004, @msg, 1;
    END;
    IF EXISTS (SELECT 1 FROM Application WHERE student_id = @student_id AND opp_id = @opp_id)
        THROW 50002, 'You have already applied to this opportunity. Check "My applications" for its status.', 1;
    IF dbo.CheckEligibility(@student_id, @opp_id) = 0
        THROW 50004, 'You are not eligible for this opportunity. Open its details and check "Missing requirements" to see what you still need.', 1;
    IF dbo.GetRemainingCapacity(@opp_id) <= 0
        THROW 50004, 'This opportunity is full. Choose another opportunity or contact the program coordinator.', 1;
    IF EXISTS (SELECT 1 FROM ThesisTopic WHERE opp_id = @opp_id) AND dbo.HasAcceptedThesis(@student_id) = 1
        THROW 50004, 'You already hold an accepted thesis, so you cannot apply to another thesis topic.', 1;

    INSERT INTO Application (student_id, opp_id, info, status) VALUES (@student_id, @opp_id, @info, 'Pending');
    SET @app_id = SCOPE_IDENTITY();

    SELECT CONCAT('Your application #', @app_id, ' to "', @title, '" was submitted and is pending.') AS Message, @app_id AS NewId;
END;
GO

-- 8.13  Upload a document reference for an application
CREATE OR ALTER PROCEDURE dbo.UploadApplicationDocument
    @app_id   INT,
    @doc_type VARCHAR(50),
    @file_ref VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @status VARCHAR(20);
    SELECT @status = status FROM Application WHERE app_id = @app_id;

    IF @status IS NULL
        THROW 50003, 'Application not found.', 1;
    IF @status = 'Withdrawn'
        THROW 50004, 'Documents cannot be added to a withdrawn application.', 1;
    IF NULLIF(LTRIM(RTRIM(@doc_type)), '') IS NULL OR NULLIF(LTRIM(RTRIM(@file_ref)), '') IS NULL
        THROW 50001, 'The document type and file are required.', 1;

    INSERT INTO ApplicationDocument (app_id, doc_type, file_ref) VALUES (@app_id, @doc_type, @file_ref);
    SELECT 'Document uploaded.' AS Message, CAST(SCOPE_IDENTITY() AS INT) AS NewId;
END;
GO

-- 8.14  Withdraw a pending application (only the owner can withdraw it)
CREATE OR ALTER PROCEDURE dbo.WithdrawApplication
    @app_id     INT,
    @student_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @status VARCHAR(20), @owner INT, @msg NVARCHAR(400);
    SELECT @status = status, @owner = student_id FROM Application WHERE app_id = @app_id;

    IF @status IS NULL OR @owner <> @student_id
        THROW 50003, 'Application not found among your applications.', 1;
    IF @status <> 'Pending'
    BEGIN
        SET @msg = CONCAT('This application is already ', @status, '. Only pending applications can be withdrawn.');
        THROW 50004, @msg, 1;
    END;

    UPDATE Application SET status = 'Withdrawn' WHERE app_id = @app_id;
    EXEC dbo.NotifyApplicationStatus @app_id = @app_id;

    SELECT CONCAT('Application #', @app_id, ' was withdrawn.') AS Message, @app_id AS NewId;
END;
GO

/* ---------------------------------------------------------------------------
   SECTION 9 - ANY PORTAL USER
   --------------------------------------------------------------------------- */

-- 9.3  Mark one of my notifications as read
CREATE OR ALTER PROCEDURE dbo.MarkNotificationRead
    @notif_id     INT,
    @recipient_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Notification WHERE notif_id = @notif_id AND recipient_id = @recipient_id)
        THROW 50003, 'Notification not found among your notifications.', 1;
    IF EXISTS (SELECT 1 FROM Notification WHERE notif_id = @notif_id AND is_read = 1)
        THROW 50004, 'This notification is already marked as read.', 1;

    UPDATE Notification SET is_read = 1, read_at = GETDATE() WHERE notif_id = @notif_id;
    SELECT 'Notification marked as read.' AS Message, @notif_id AS NewId;
END;
GO

-- 9.4  Mark all my notifications as read
CREATE OR ALTER PROCEDURE dbo.MarkAllNotificationsRead
    @recipient_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @count INT;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @recipient_id)
        THROW 50003, 'Person not found.', 1;

    UPDATE Notification SET is_read = 1, read_at = GETDATE()
    WHERE recipient_id = @recipient_id AND is_read = 0;
    SET @count = @@ROWCOUNT;

    SELECT CONCAT(@count, ' notification(s) marked as read.') AS Message, @count AS NewId;
END;
GO

/* ============================================================================
   PART 7 - TEST BLOCK
   One EXEC / SELECT for every procedure and function, using the sample data.
   Select the lines you want to try and press F5 (they change data, so the block
   is commented out). Re-run the whole script to reset the sample data.
   Ids used:  students 3-7, academics 8-11 (coordinators 8 and 10, program
   coordinators 9 and 10), partner professors 12-14, company reps 15-16,
   admins 1-2.
   ============================================================================ */
/*
USE GIUConnect;

-- Section 1: System Admin
SELECT * FROM dbo.ViewPersonInfo(8);
EXEC dbo.AddStudent 'Test Student', 'test.student@student.giu.example', '+20 1', '13-9999', 3, 2.00, 'B1', NULL, 1;
EXEC dbo.AddGIUAcademic 'Dr. Test Academic', 'test.academic@giu.example', NULL, 'Lecturer', 1;
EXEC dbo.AddPartnerProfessor 'Test Professor', 'test.prof@tu-berlin.example', NULL, 'Prof. Dr.', 1;
EXEC dbo.AddCompanyRep 'Test Rep', 'test.rep@company.example', NULL, 'Test GmbH', 'IT', 'HR', 'Berlin';
EXEC dbo.UpdatePersonContact 4, 'omar.khaled@student.giu.example', '+20 111 111 1111';
EXEC dbo.UpdateAccountStatus 6, 'Suspended';
EXEC dbo.RegisterTopicProvider 13;
EXEC dbo.RegisterInterviewer 9, 'Program Panel';
EXEC dbo.AddFaculty 'Architecture', 'Architecture and urban design';
EXEC dbo.AddDepartment 'Software Engineering', 'SE department', 1;
EXEC dbo.AddProgram 'MSc Computer Science', 'Master', 120, 'Master in CS', 1;
EXEC dbo.ClassifyProgram 3, 2;
EXEC dbo.AddCourse 'CSEN501', 'Cloud Computing', 4, 5, 1;
EXEC dbo.AddPrerequisite 4, 1;
EXEC dbo.AddField 'Architecture', 'Architecture and design';
EXEC dbo.AddResearchArea 'Computer Vision', 'Images and video', 2;
EXEC dbo.AddSkill 'C++', 'Programming', 'C++ programming';
EXEC dbo.AddPartnerUniversity 'University of Vienna', 'Austria', 'Vienna', 'Partner in Vienna', 'Prospective', 'intl@univie.example';
EXEC dbo.AddPartnerDepartment 'Informatics', 'Faculty of Computer Science', 4;
EXEC dbo.AddPartnerProgram 'MSc Data Science', 'Master', 'Data science program', 3, 2;
SELECT * FROM dbo.GetUserStatsByRole();
EXEC dbo.SendNotification 3, 'Please update your CV.', 'General', 'Normal';

-- Section 2: Cooperation Coordinator
DECLARE @s DATE = CAST(GETDATE() AS DATE);
DECLARE @e DATE = DATEADD(YEAR, 2, @s);
EXEC dbo.CreateMobilityAgreement 'GIU - RWTH Exchange', 'CS exchange', @s, @e, 4, 8, 'One semester', NULL, 4, 'Tuition waiver';
EXEC dbo.CreateResearchAgreement 'GIU - Stuttgart Research', 'Robotics', @s, @e, 3, 10, 'Joint IP', 'DFG';
EXEC dbo.CreateGeneralMoU 'GIU - PoliMi MoU', 'General', @s, @e, 2, 10, 'Cooperation', 'All fields', 'Every 3 years';
EXEC dbo.AddAgreementProgram 1, 3;
EXEC dbo.AddAgreementSemester 3, 'Summer';
EXEC dbo.AddAgreementResearchArea 2, 3;
EXEC dbo.UpdateAgreementStatus 4, 'Suspended';
SELECT * FROM dbo.GetExpiringAgreements(30);
SELECT * FROM dbo.ViewPartnerHistory(1);
SELECT dbo.GetAgreementSeatUsage(1) AS seat_usage_percentage;
DECLARE @v1 DATE = DATEADD(DAY, 100, CAST(GETDATE() AS DATE));
DECLARE @v2 DATE = DATEADD(DAY, 103, CAST(GETDATE() AS DATE));
EXEC dbo.ScheduleProfessorVisit 13, 3, 8, 2, @v1, @v2, 'Robotics talks', 'Flight', 'Hotel';
DECLARE @dt DATETIME = DATEADD(HOUR, 14, CAST(DATEADD(DAY, 18, CAST(GETDATE() AS DATE)) AS DATETIME));
EXEC dbo.AddAgendaItem 1, 'Social', 'Dinner with faculty', @dt, 'Campus restaurant', 'Faculty members';
EXEC dbo.NotifyVisitAgenda 1;
EXEC dbo.UpdateVisitStatus 3, 'Scheduled';
EXEC dbo.CompleteProfessorVisit 2, 'Updated report: workshop date fixed.';   -- error: already completed
EXEC dbo.AddVisitOutcome 4, 'Guest lecture recorded and published';
SELECT * FROM dbo.ViewVisitsInPeriod(DATEADD(DAY, -365, GETDATE()), DATEADD(DAY, 365, GETDATE()));
SELECT * FROM dbo.GetFacultyDashboard(1);
SELECT * FROM dbo.GetPartnerDashboard();
SELECT * FROM dbo.GetTopPartners(2);
SELECT * FROM dbo.RankPartnersByActivity();
SELECT * FROM dbo.GetMobilityTrend();

-- Section 3: Program Coordinator
DECLARE @o DATE = CAST(GETDATE() AS DATE);
DECLARE @c DATE = DATEADD(DAY, 30, @o);
EXEC dbo.CreateShortProgram 'Cyber Security Bootcamp', 'Hands-on bootcamp', @o, @c, 15, 'Onsite', NULL, '3 days', 'GIU campus', 'Lunch provided', NULL;
EXEC dbo.CreateMobilityProgram 'Exchange at Stuttgart', 'Exchange semester', @o, @c, 2, 'Onsite', NULL, 'Exchange', '1 semester', NULL, 3;
EXEC dbo.AddOpportunityField 2, 1;
EXEC dbo.AddEligibleProgram 2, 1;
EXEC dbo.AddOpportunityPrerequisite 7, 2;
EXEC dbo.AddRequiredSkill 2, 5;
EXEC dbo.AddLanguageRequirement 2, 'English B1';
DECLARE @rd DATE = DATEADD(DAY, 50, CAST(GETDATE() AS DATE));
EXEC dbo.AddRelevantDate 2, @rd;
EXEC dbo.UpdateOpportunityStatus 11, 'Closed';
SELECT * FROM dbo.ViewOpportunityApplications(3);
DECLARE @idate DATE = DATEADD(DAY, 2, CAST(GETDATE() AS DATE));
EXEC dbo.ScheduleInterview 5, @idate, '11:30', 'Online';
EXEC dbo.AssignInterviewer 1, 2;
EXEC dbo.DecideApplication 4, 'Accepted';   -- refused: opportunity 3 is full
EXEC dbo.DecideApplication 8, 'Accepted';   -- refused: student 7 already holds an accepted thesis
EXEC dbo.DecideApplication 16, 'Accepted';  -- succeeds
SELECT dbo.GetRemainingCapacity(1) AS remaining_seats;
DECLARE @ps DATE = DATEADD(DAY, 60, CAST(GETDATE() AS DATE));
DECLARE @pe DATE = DATEADD(DAY, 240, CAST(GETDATE() AS DATE));
EXEC dbo.CreateParticipation 16, @ps, @pe;
EXEC dbo.UpdateMobilityStatus 1, 'Visa Approved', NULL, NULL, NULL;
EXEC dbo.UpdateProgramParticipation 7, 'Paid', NULL, NULL;
EXEC dbo.RecordCourseEquivalency 1, 'Cloud Infrastructure', 6.0, 4.0, 11;
EXEC dbo.DecideCourseEquivalency 4, 'Machine Learning Lab', 'Approved';
SELECT dbo.GetTransferredCredits(3) AS transferred_credits;
EXEC dbo.LinkFundingToMobility 2, 2;
SELECT * FROM dbo.GetOpportunityFillRates();
SELECT * FROM dbo.GetApplicationStatsByType();
EXEC dbo.NotifyUpcomingDeadlines 30;

-- Section 4: GIU Academic
EXEC dbo.DeclareResearchInterest 10, 1;
EXEC dbo.RemoveResearchInterest 10, 1;
SELECT * FROM dbo.ViewSupervisedTopics(8);
SELECT * FROM dbo.FindPartnerCollaborators(8);
SELECT * FROM dbo.FindCoSupervisors(6);
SELECT * FROM dbo.ViewTopicApplicants(5);
SELECT dbo.CheckEligibility(3, 1) AS eligible_3_1, dbo.CheckEligibility(3, 7) AS eligible_3_7;
EXEC dbo.EvaluateInterview 5, 'Failed', 'Confirmed after review.';
DECLARE @rs DATE = CAST(GETDATE() AS DATE);
DECLARE @re DATE = DATEADD(YEAR, 1, @rs);
EXEC dbo.CreateResearchProject 'Arabic NLP Benchmarks', 'Benchmarks for Arabic NLP', @rs, @re, 2, 9;
EXEC dbo.AddProjectArea 2, 3;
EXEC dbo.AddGIUParticipant 10, 2, 'Researcher';
DECLARE @dl DATE = DATEADD(DAY, 90, CAST(GETDATE() AS DATE));
EXEC dbo.AddProjectDeadline 1, @dl;
EXEC dbo.RecordResearchOutput 2, 'Report', 'Requirements report', @dl, 'R1', 'Planned';
EXEC dbo.LinkProjectToFunding 2, 3;
SELECT * FROM dbo.ViewProjectOutputs(1) ORDER BY output_date;
SELECT * FROM dbo.GetMyProjectDeadlines(8, 365);
SELECT * FROM dbo.ViewMyCoordinatedVisits(8);

-- Section 5: Partner Professor
EXEC dbo.DeclarePartnerInterest 13, 3;
SELECT * FROM dbo.FindGIUCollaborators(12);
EXEC dbo.AcceptCoSupervision 6, 14;
SELECT * FROM dbo.ViewCoSupervisedTopics(12);
DECLARE @q1 DATE = DATEADD(DAY, 300, CAST(GETDATE() AS DATE));
DECLARE @q2 DATE = DATEADD(DAY, 302, CAST(GETDATE() AS DATE));
EXEC dbo.RequestVisit 12, 2, 1, @q1, @q2, 'Second NLP visit';
SELECT * FROM dbo.ViewVisitAgenda(1) ORDER BY seq_no;
EXEC dbo.JoinResearchProject 12, 2, 'Advisor';
SELECT * FROM dbo.ViewMyResearchProjects(12);
SELECT * FROM dbo.ViewMyUniversityPrograms(12);

-- Section 6: Company Representative
EXEC dbo.UpdateCompanyProfile 15, 'Siemens AG', 'Industrial Technology', 'Head of HR', 'Munich';
EXEC dbo.OfferPlacement 11, 16;
SELECT * FROM dbo.ViewMyPlacements(15);
SELECT * FROM dbo.ViewPlacementApplicants(7, 15);
SELECT dbo.GetSkillMatch(3, 7) AS skill_match_percentage;
EXEC dbo.ClosePlacement 7, 15;

-- Section 7: Topic Provider
DECLARE @to DATE = CAST(GETDATE() AS DATE);
DECLARE @tc DATE = DATEADD(DAY, 40, @to);
EXEC dbo.SubmitThesisTopic 9, 'LLM Evaluation for Arabic', 'Evaluate LLMs on Arabic tasks', @to, @tc, 2, 'Hybrid', NULL,
     'Benchmark and paper', NULL, NULL, NULL, 9, 12;
EXEC dbo.AddThesisArea 5, 7;
EXEC dbo.UpdateThesisTopic 6, NULL, 2, NULL;
SELECT * FROM dbo.ViewMySubmittedTopics(8);
SELECT * FROM dbo.ViewTopicsWithoutCoSupervisor();

-- Section 8: Student
SELECT * FROM dbo.ViewMyProfile(3);
SELECT * FROM dbo.ViewMyFields(3);
EXEC dbo.UpdateStudentProfile 3, 8, 'C1', 'cv/mariam_hassan_v2.pdf';
EXEC dbo.AddInterest 4, 'Cloud Computing';
EXEC dbo.AddCompletedCourse 4, 11;
EXEC dbo.AddMySkill 3, 8;
SELECT * FROM dbo.BrowseOpenOpportunities('ThesisTopic');
SELECT * FROM dbo.ViewOpportunityDetails(1);
SELECT * FROM dbo.ViewEligibleOpportunities(3);
SELECT * FROM dbo.ViewMissingRequirements(3, 7);
SELECT * FROM dbo.RecommendThesisTopics(3) ORDER BY recommendation_rank;
EXEC dbo.SubmitApplication 7, 1, 'Interested in the AI summer school.';
EXEC dbo.UploadApplicationDocument 1, 'Transcript', 'docs/app1_transcript.pdf';
EXEC dbo.WithdrawApplication 5, 5;
SELECT * FROM dbo.ViewMyApplications(3);
SELECT * FROM dbo.ViewMyInterviews(3);
SELECT dbo.HasAcceptedThesis(7) AS has_accepted_thesis;
SELECT * FROM dbo.ViewMyParticipations(3);
SELECT * FROM dbo.ViewMyCourseEquivalencies(3);
SELECT * FROM dbo.BrowseFunding('All');
EXEC dbo.NotifyApplicationStatus 3;

-- Section 9: Any portal user
SELECT * FROM dbo.ViewMyNotifications(3, 0) ORDER BY created_at DESC;
SELECT dbo.GetUnreadCount(3) AS unread;
EXEC dbo.MarkNotificationRead 2, 3;
EXEC dbo.MarkAllNotificationsRead 3;
*/
