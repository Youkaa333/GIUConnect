using GIUConnect.Web.Data;
using GIUConnect.Web.Helpers;
using GIUConnect.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GIUConnect.Web.Controllers;

/// <summary>
/// General component (b, d, e) for System Admins: add users, view any person's complete
/// information, change account status. Also: send a notification (Component 5).
/// </summary>
[Authorize(Roles = Roles.SystemAdmin)]
public class AdminController : AppController
{
    public AdminController(Db db, Lookups lookups) : base(db, lookups) { }

    // ------------------------------------------------------------------ add users (b)
    [HttpGet]
    public IActionResult AddUser(string role = "Student")
    {
        FillUserDropdowns();
        return View(new AddUserViewModel { Role = role });
    }

    [HttpPost]
    public IActionResult AddUser(AddUserViewModel m)
    {
        if (!ModelState.IsValid)
        {
            FormInvalid();
            FillUserDropdowns();
            return View(m);
        }

        try
        {
            // 1) create the person with the Milestone 2 procedure of the chosen kind
            ProcResult result = m.Role switch
            {
                "Student" => Db.ExecProc("AddStudent",
                    Db.P("@full_name", m.FullName), Db.P("@email", m.Email), Db.P("@phone", m.Phone),
                    Db.P("@student_no", m.StudentNo), Db.P("@current_semester", m.CurrentSemester),
                    Db.P("@gpa", m.Gpa), Db.P("@language_level", m.LanguageLevel), Db.P("@cv", m.Cv),
                    Db.P("@program_id", m.ProgramId)),
                "GIUAcademic" => Db.ExecProc("AddGIUAcademic",
                    Db.P("@full_name", m.FullName), Db.P("@email", m.Email), Db.P("@phone", m.Phone),
                    Db.P("@academic_rank", m.AcademicRank), Db.P("@dept_id", m.DeptId)),
                "PartnerProfessor" => Db.ExecProc("AddPartnerProfessor",
                    Db.P("@full_name", m.FullName), Db.P("@email", m.Email), Db.P("@phone", m.Phone),
                    Db.P("@title", m.Title), Db.P("@pdept_id", m.PDeptId)),
                _ => Db.ExecProc("AddCompanyRep",
                    Db.P("@full_name", m.FullName), Db.P("@email", m.Email), Db.P("@phone", m.Phone),
                    Db.P("@company_name", m.CompanyName), Db.P("@sector", m.Sector),
                    Db.P("@position", m.Position), Db.P("@location", m.Location))
            };

            // 2) give the new account its login password (Milestone 3 login addition)
            Db.ExecProc("SetAccountPassword", Db.P("@person_id", result.NewId), Db.P("@password", m.Password));

            Success(result.Message + " The account can now log in with the password you chose.");
            return RedirectToAction(nameof(Person), new { id = result.NewId });
        }
        catch (SqlException ex)
        {
            Error(Db.FriendlyError(ex));
            FillUserDropdowns();
            return View(m);
        }
    }

    private void FillUserDropdowns()
    {
        ViewBag.Programs = Lookups.Programs();
        ViewBag.Departments = Lookups.Departments();
        ViewBag.PartnerDepartments = Lookups.PartnerDepartments();
    }

    // ------------------------------------------------------------------ person list + details (d)
    [HttpGet]
    public IActionResult Persons(string? q)
    {
        ViewBag.Search = q;
        return View(Lookups.PersonTable(q));
    }

    [HttpGet]
    public IActionResult Person(int id)
    {
        var info = ReadTable("SELECT * FROM dbo.ViewPersonInfo(@person_id)", Db.P("@person_id", id));
        if (info.Rows.Count == 0)
        {
            Error("This person does not exist. Choose a person from the list.");
            return RedirectToAction(nameof(Persons));
        }
        return View(info.Rows[0]);
    }

    // ------------------------------------------------------------------ account status (e)
    [HttpPost]
    public IActionResult UpdateAccountStatus(int personId, string accountStatus)
    {
        if (personId == CurrentUserId)
            Error("You cannot change the status of your own account. Ask another system admin to do it.");
        else
            RunProc("UpdateAccountStatus", Db.P("@person_id", personId), Db.P("@account_status", accountStatus));

        return RedirectToAction(nameof(Person), new { id = personId });
    }

    // extra actions on the person page, all calling Milestone 2 procedures
    [HttpPost]
    public IActionResult UpdateContact(int personId, string email, string? phone)
    {
        RunProc("UpdatePersonContact", Db.P("@person_id", personId), Db.P("@email", email), Db.P("@phone", phone));
        return RedirectToAction(nameof(Person), new { id = personId });
    }

    [HttpPost]
    public IActionResult RegisterTopicProvider(int personId)
    {
        RunProc("RegisterTopicProvider", Db.P("@person_id", personId));
        return RedirectToAction(nameof(Person), new { id = personId });
    }

    [HttpPost]
    public IActionResult RegisterInterviewer(int personId, string role)
    {
        RunProc("RegisterInterviewer", Db.P("@person_id", personId), Db.P("@role", role));
        return RedirectToAction(nameof(Person), new { id = personId });
    }

    // ------------------------------------------------------------------ send notification (Component 5)
    [HttpGet]
    public IActionResult SendNotification(int? recipientId)
    {
        ViewBag.Persons = Lookups.Persons();
        return View(new SendNotificationViewModel { RecipientId = recipientId });
    }

    [HttpPost]
    public IActionResult SendNotification(SendNotificationViewModel m)
    {
        if (!ModelState.IsValid)
        {
            FormInvalid();
            ViewBag.Persons = Lookups.Persons();
            return View(m);
        }

        if (RunProc("SendNotification",
                Db.P("@recipient_id", m.RecipientId), Db.P("@message", m.Message),
                Db.P("@category", m.Category), Db.P("@urgency", m.Urgency)))
            return RedirectToAction(nameof(SendNotification));

        ViewBag.Persons = Lookups.Persons();
        return View(m);
    }
}
