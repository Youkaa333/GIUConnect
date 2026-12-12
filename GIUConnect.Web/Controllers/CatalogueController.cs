using GIUConnect.Web.Data;
using GIUConnect.Web.Helpers;
using GIUConnect.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace GIUConnect.Web.Controllers;

/// <summary>Component 1 - Academic catalogue (System Admin): add program, course, partner university.</summary>
[Authorize(Roles = Roles.SystemAdmin)]
public class CatalogueController : AppController
{
    public CatalogueController(Db db, Lookups lookups) : base(db, lookups) { }

    public IActionResult Index() => View();

    // ------------------------------------------------------------------ a) AddProgram
    [HttpGet]
    public IActionResult AddProgram()
    {
        ViewBag.Departments = Lookups.Departments();
        return View(new AddProgramViewModel());
    }

    [HttpPost]
    public IActionResult AddProgram(AddProgramViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("AddProgram",
                    Db.P("@name", m.Name), Db.P("@degree_level", m.DegreeLevel),
                    Db.P("@total_credit_hours", m.TotalCreditHours), Db.P("@description", m.Description),
                    Db.P("@dept_id", m.DeptId)))
                return RedirectToAction(nameof(AddProgram));
        }
        else FormInvalid();

        ViewBag.Departments = Lookups.Departments();
        return View(m);
    }

    // ------------------------------------------------------------------ b) AddCourse
    [HttpGet]
    public IActionResult AddCourse()
    {
        ViewBag.Programs = Lookups.Programs();
        return View(new AddCourseViewModel());
    }

    [HttpPost]
    public IActionResult AddCourse(AddCourseViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("AddCourse",
                    Db.P("@code", m.Code.Trim().ToUpper()), Db.P("@title", m.Title),
                    Db.P("@credit_hours", m.CreditHours), Db.P("@level", m.Level),
                    Db.P("@program_id", m.ProgramId)))
                return RedirectToAction(nameof(AddCourse));
        }
        else FormInvalid();

        ViewBag.Programs = Lookups.Programs();
        return View(m);
    }

    // ------------------------------------------------------------------ c) AddPartnerUniversity
    [HttpGet]
    public IActionResult AddPartnerUniversity() => View(new AddPartnerUniversityViewModel());

    [HttpPost]
    public IActionResult AddPartnerUniversity(AddPartnerUniversityViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("AddPartnerUniversity",
                    Db.P("@name", m.Name), Db.P("@country", m.Country), Db.P("@city", m.City),
                    Db.P("@description", m.Description), Db.P("@partnership_status", m.PartnershipStatus),
                    Db.P("@contact_info", m.ContactInfo)))
                return RedirectToAction(nameof(AddPartnerUniversity));
        }
        else FormInvalid();

        return View(m);
    }
}
