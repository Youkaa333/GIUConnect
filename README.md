# GIU Germany Connect – Academic Opportunities and Cooperation Portal

Databases course project, GIU, Winter 2026 (Dr Caroline Sabty).

* **Milestone 2**: SQL Server database: tables, sample data, every stored procedure and function from the user stories.
* **Milestone 3**: ASP.NET Core MVC website (C#, Razor, Bootstrap 5). It reads and changes data **only through the
  Milestone 2 procedures and functions**, using ADO.NET (`Microsoft.Data.SqlClient`). There is no Entity Framework.

```
GIUConnect.sln
GIUConnect.Web/                 ASP.NET Core MVC project (net10.0)
  Controllers/                  one controller per area (Account, Admin, Catalogue, Student, Cooperation,
                                Visits, Opportunities, Applications, Selection, Research, Notifications, Dashboard)
  Data/Db.cs                    the only class that talks to SQL Server (ExecProc / Query / Scalar)
  Data/Lookups.cs               read-only queries that fill the dropdowns (see "Notes" below)
  Models/                       view models with validation attributes
  Views/                        Razor pages; Shared/_Layout (role-aware navbar), _Alerts (green/red messages)
  wwwroot/uploads/profile-pictures/   uploaded profile pictures (not committed)
Database/
  01_GIUConnect_MS2.sql         Milestone 2: database, tables, sample data, procedures, functions, tests
  02_MS3_changes.sql            Milestone 3: login / registration additions (run after 01)
  GIUConnect_Full.sql           01 + 02 in one file (this is the file to run)
docs/AI_Usage.md                how AI was used (for the submission PDF)
```

## 1. Database setup

Requirements: SQL Server 2019 or newer (Express, Developer, LocalDB or Docker) and SSMS or Azure Data Studio.

1. Open `Database/GIUConnect_Full.sql` in SSMS.
2. Execute the whole file (F5). It **drops and re-creates** the `GIUConnect` database, then creates the tables,
   sample data, functions and procedures, and adds the Milestone 3 login objects. It also gives every sample
   user the demo password.
3. Optional: the commented test block at the end of `01_GIUConnect_MS2.sql` contains one test call for every procedure and function.

You can also run `01_GIUConnect_MS2.sql` and then `02_MS3_changes.sql` separately. The result is the same.

## 2. Connection string

The connection string is in `GIUConnect.Web/appsettings.json` under `ConnectionStrings:GIUConnect`. The default is **LocalDB** (it comes with Visual Studio):

```json
"GIUConnect": "Server=(localdb)\\MSSQLLocalDB;Database=GIUConnect;Trusted_Connection=True;TrustServerCertificate=True;"
```

Change `Server=` to match your installation:

| SQL Server installation | Connection string |
|---|---|
| Default instance (Developer / full) | `Server=localhost;Database=GIUConnect;Trusted_Connection=True;TrustServerCertificate=True;` |
| SQL Server Express | `Server=localhost\SQLEXPRESS;Database=GIUConnect;Trusted_Connection=True;TrustServerCertificate=True;` |
| LocalDB (comes with Visual Studio) | `Server=(localdb)\MSSQLLocalDB;Database=GIUConnect;Trusted_Connection=True;TrustServerCertificate=True;` |
| Docker (SQL login) | `Server=localhost,1433;Database=GIUConnect;User Id=sa;Password=<your sa password>;TrustServerCertificate=True;` |

In JSON the backslash must be doubled: `localhost\\SQLEXPRESS` and `(localdb)\\MSSQLLocalDB`.
Do not commit a connection string that contains a real password. Keep it in a local file instead:
`appsettings.Local.json` is git-ignored, or you can use `dotnet user-secrets`.

## 3. Run the website

**Visual Studio 2026:** open `GIUConnect.sln`, make sure `GIUConnect.Web` is the startup project, press **F5**.

**Command line** (.NET 10 SDK):

```
dotnet build
dotnet run --project GIUConnect.Web
```

Then open https://localhost:7180 (or http://localhost:5180).
Bootstrap, Bootstrap Icons and jQuery validation load from a CDN, so the browser needs internet access.

## 4. Demo logins

Every sample user has the password **`Giu@2026`**. It is a demo-only password, set by `02_MS3_changes.sql`.

| Role(s) | Email |
|---|---|
| System admin | `amira.salem@giu.example` |
| System admin | `mohamed.ezz@giu.example` |
| Student | `mariam.hassan@student.giu.example` |
| Student | `omar.khaled@student.giu.example` |
| Student | `nour.samir@student.giu.example` |
| Student – **suspended** (login is refused) | `hady.nasser@student.giu.example` |
| GIU academic + cooperation coordinator + topic provider + interviewer | `ahmed.fathy@giu.example` |
| GIU academic + program coordinator + topic provider | `sara.nabil@giu.example` |
| GIU academic + cooperation coordinator + program coordinator | `karim.youssef@giu.example` |
| GIU academic + interviewer | `hana.ali@giu.example` |
| Partner professor + topic provider + interviewer (TU Berlin) | `klaus.weber@tu-berlin.example` |
| Partner professor | `anna.schmidt@tu-berlin.example` |
| Partner professor | `marco.rossi@polimi.example` |
| Company representative + topic provider + interviewer (Siemens) | `jana.fischer@siemens.example` |
| Company representative (Vodafone) | `tarek.mansour@vodafone.example` |

You can also create a new admin from **Create an admin account** on the login page.
A user with several roles sees the menus of all of their roles.

## 5. Milestone 3 database changes (`02_MS3_changes.sql`)

The MS3 rules allow new procedures only for registration, login and logout. The script adds:

| Object | Why |
|---|---|
| `Person.password_hash`, `Person.password_salt` | The password is stored as a salted SHA2_256 hash (`HASHBYTES`), never as plain text. |
| `RegisterSystemAdmin(@full_name, @email, @phone, @password, @person_id OUTPUT)` | General a) – an admin registers their own account. |
| `SetAccountPassword(@person_id, @password)` | General b) – gives an account its password right after `AddStudent` / `AddGIUAcademic` / `AddPartnerProfessor` / `AddCompanyRep`. The Milestone 2 signatures stay unchanged. |
| `UserLogin(@email, @password)` | General c) – checks the password. A deactivated or suspended account is refused with a clear message. It returns the person and the list of their roles. |
| `Person.profile_picture` (nullable) + `SetProfilePicture(@person_id, @profile_picture)` | Bonus – the uploaded file is saved in `wwwroot/uploads/profile-pictures`. Only its path is stored. This is the one procedure that goes beyond login and registration, and it exists only for the bonus. |

Logout is done by the website: the authentication cookie is deleted.

**Fixes to Milestone 2 procedures/functions: none.** Every procedure and function is used with its Milestone 2 signature.
If a later fix is needed, it goes at the end of `02_MS3_changes.sql` with `CREATE OR ALTER` and is listed here.

## 6. Requirements → pages

Every page is reachable from the navbar and from the cards on the home page (Dashboard). Each user sees only the menus of their own role(s).
Each page is protected with `[Authorize(Roles = ...)]`.
Every action shows a green success alert or a red alert. The red alert gives the reason and how to correct it.

### General component

| Req. | Who | Page (menu path) | Procedures / functions |
|---|---|---|---|
| a | System admin | Login page → *Create an admin account* (`/Account/Register`) | `RegisterSystemAdmin` |
| b | System admin | Admin → *Add user* (`/Admin/AddUser`) | `AddStudent`, `AddGIUAcademic`, `AddPartnerProfessor`, `AddCompanyRep` + `SetAccountPassword` |
| c | Everyone | `/Account/Login`; user menu → *Log out* | `UserLogin` |
| d | System admin | Admin → *Persons & accounts* → *Open* (`/Admin/Person/{id}`) | `ViewPersonInfo` |
| e | System admin | same person page → *Account status* | `UpdateAccountStatus` |
| bonus | Everyone | user menu → *My account* → upload picture | `SetProfilePicture` |
| extra | System admin | person page → contact details, topic provider, interviewer | `UpdatePersonContact`, `RegisterTopicProvider`, `RegisterInterviewer` |

### Component 1 – Academic catalogue & student profiles

| Req. | Who | Page | Procedures / functions |
|---|---|---|---|
| Catalogue a | System admin | Admin → *Add program* | `AddProgram` |
| Catalogue b | System admin | Admin → *Add course* | `AddCourse` |
| Catalogue c | System admin | Admin → *Add partner university* | `AddPartnerUniversity` |
| Profiles a | Student | Student → *My profile* | `ViewMyProfile`, `ViewMyFields` |
| Profiles b | Student | My profile → *Update my profile* | `UpdateStudentProfile` |
| Profiles c | Student | My profile → *Completed courses* | `AddCompletedCourse` |
| Profiles d | Student | My profile → *My skills* | `AddMySkill` |

### Component 2 – Cooperation agreements & professor visits

| Req. | Who | Page | Procedures / functions |
|---|---|---|---|
| Agreements a | Cooperation coordinator | Cooperation → *New mobility agreement* | `CreateMobilityAgreement` |
| Agreements b | Cooperation coordinator | Cooperation → *Update agreement status* (also *Change status* in the list) | `UpdateAgreementStatus` |
| Agreements c | Cooperation coordinator | Cooperation → *Expiring agreements* (choose the number of days) | `GetExpiringAgreements` |
| Agreements d | Cooperation coordinator | Cooperation → *Partner history* | `ViewPartnerHistory` |
| Visits a | Cooperation coordinator | Cooperation → *Schedule a visit* | `ScheduleProfessorVisit` |
| Visits b | Cooperation coordinator | Cooperation → *Add agenda item* (or *Add item* on a visit) | `AddAgendaItem`, `ViewMyCoordinatedVisits` |
| Visits c | Partner professor | Research → *Request a visit to GIU* | `RequestVisit` |
| Visits d | Partner professor | Research → *My visits & agendas* → *View agenda* | `ViewVisitAgenda` |

### Component 3 – Opportunities & applications

| Req. | Who | Page | Procedures / functions |
|---|---|---|---|
| Opportunities a | Program coordinator | Programs → *New short program* | `CreateShortProgram` |
| Opportunities b | Program coordinator | Programs → *Add eligible program* (opens automatically after a) | `AddEligibleProgram` |
| Opportunities c | Topic provider | Research → *Submit thesis topic* | `SubmitThesisTopic`, `ViewMySubmittedTopics` |
| Applications a | Student | Student → *Browse opportunities* (type tabs) | `BrowseOpenOpportunities`, `GetRemainingCapacity` |
| Applications b | Student | *Details & apply* on any opportunity | `ViewOpportunityDetails`, `CheckEligibility`, `ViewMissingRequirements` |
| Applications c | Student | Student → *Opportunities I am eligible for* | `ViewEligibleOpportunities` |
| Applications d | Student | opportunity details → *Submit application* | `SubmitApplication` |
| Applications e | Student | Student → *My applications* → *Withdraw* (pending only) | `WithdrawApplication` |
| Applications f | Student | Student → *My applications* | `ViewMyApplications` |

### Component 4 – Interviews, decisions & participations

| Req. | Who | Page | Procedures / functions |
|---|---|---|---|
| Selection a | Program coordinator | Programs → *Applications & selection* → choose opportunity | `ViewOpportunityApplications`, `GetRemainingCapacity` |
| Selection b | Program coordinator | same page → date / time / mode → calendar button | `ScheduleInterview` |
| Selection c | Program coordinator | same page → *Accept* / *Reject* | `DecideApplication` |
| Selection d | Student | Student → *My interviews* (upcoming / past) | `ViewMyInterviews` |
| Participations a | Program coordinator | accepted application → *Create participation* | `CreateParticipation` |
| Participations b | Student | Student → *My participations* | `ViewMyParticipations` |

### Component 5 – Research, notifications & dashboards

| Req. | Who | Page | Procedures / functions |
|---|---|---|---|
| Research a | GIU academic | Research → *New research project* | `CreateResearchProject` |
| Research b | Partner professor | Research → *Join a research project* | `JoinResearchProject` |
| Research c | Partner professor | Research → *My research projects* | `ViewMyResearchProjects` |
| Notifications a | System admin | Admin → *Send notification* (or from a person's page) | `SendNotification` |
| Notifications b | Everyone | bell icon (unread badge) → *Mark read* / *Mark all as read* | `ViewMyNotifications`, `MarkNotificationRead`, `MarkAllNotificationsRead`, `GetUnreadCount` |
| Dashboards a | Cooperation coordinator | Cooperation → *Partner dashboard* | `GetPartnerDashboard` |
| Dashboards b | Program coordinator | Programs → *Fill rates* | `GetOpportunityFillRates` |

## 7. Notes for the evaluation

* **Db.cs** is the only database class. `ExecProc` runs a stored procedure (`CommandType.StoredProcedure`) and
  returns its confirmation (`Message`, `NewId`) and any result rows. It also collects `PRINT` messages through `InfoMessage`.
  `Query` reads a table-valued function, and `Scalar` reads a scalar function.
  When SQL Server raises an error, `Db.FriendlyError` turns it into a sentence for the red alert. The `THROW` messages we wrote
  in Milestone 2 are shown as they are. A stack trace is never shown.
* **Lookups.cs** contains only read-only `SELECT`s that fill dropdowns (the rules say to choose from lists, not to type ids).
  All business logic and all inserts and updates go through the Milestone 2 procedures.
* **Authentication**: a cookie with the claims person id, name, email, roles (one claim per role, from `UserLogin`) and picture.
  "My" pages always use the person id from the cookie, never one from the URL.
* **Validation** happens twice: in the browser (DataAnnotations + jQuery validation, date-order check in `site.js`) and
  again in the database procedures.
