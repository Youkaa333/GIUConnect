# Use of AI in the project

*(Text for the "use of AI" section of the submission PDF. Complete the parts in [brackets] before submitting.)*

## Tool

**Claude Code** (Anthropic), an AI coding assistant that runs in Visual Studio Code. It reads the project files and
proposes or writes code that we then review.

## How it was used

* We gave it the Milestone 2 user stories and the Milestone 3 description, together with our own instructions:
  naming rules, the database design, the page structure, and the rule to use only stored procedures through ADO.NET.
* It produced first drafts. We reviewed every file, ran the scripts and the website, tested every page with each
  demo user, and corrected what was wrong. [List here the changes you made yourselves.]
* We used it to check that every procedure and function name and signature in the user stories exists in our script.
* We used it to explain code (for example cookie authentication, reading several result sets with `SqlDataReader`,
  and the `RANK` / `LAG` window functions), so that each team member can explain their component.

## Where (files / parts)

| Part | Files | AI involvement |
|---|---|---|
| Milestone 2 database | `Database/01_GIUConnect_MS2.sql` | Draft of tables, sample data, procedures, functions and the test block; reviewed and tested by us |
| Milestone 3 login additions | `Database/02_MS3_changes.sql` | Draft of the password columns, `RegisterSystemAdmin`, `SetAccountPassword`, `UserLogin`, `SetProfilePicture` |
| Data access | `GIUConnect.Web/Data/Db.cs`, `Data/Lookups.cs` | Draft of the ADO.NET helper and the dropdown queries |
| Website | `GIUConnect.Web/Controllers`, `Models`, `Views`, `wwwroot` | Draft of controllers, view models, Razor pages, layout, CSS and JS |
| Documentation | `README.md`, this file | Draft |

## Team members and components

| Member | Component | Own work / what they can explain |
|---|---|---|
| [name] | General + Component 4 | [...] |
| [name] | Component 1 | [...] |
| [name] | Component 2 | [...] |
| [name] | Component 3 | [...] |
| [name] | Component 5 | [...] |
