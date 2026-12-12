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
