using GIUConnect.Web.Data;
using GIUConnect.Web.Helpers;
using GIUConnect.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace GIUConnect.Web.Controllers;

/// <summary>Component 5 - Research collaboration.</summary>
public class ResearchController : AppController
{
    public ResearchController(Db db, Lookups lookups) : base(db, lookups) { }

    // a) a GIU academic creates a project and becomes its principal investigator
    [Authorize(Roles = Roles.GIUAcademic)]
    [HttpGet]
    public IActionResult Create()
    {
        ViewBag.Agreements = Lookups.ActiveResearchAgreements();
        return View(new ResearchProjectViewModel { StartDate = DateTime.Today, EndDate = DateTime.Today.AddYears(1) });
    }

    [Authorize(Roles = Roles.GIUAcademic)]
    [HttpPost]
    public IActionResult Create(ResearchProjectViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("CreateResearchProject",
                    Db.P("@title", m.Title), Db.P("@description", m.Description),
                    Db.P("@start_date", m.StartDate), Db.P("@end_date", m.EndDate),
                    Db.P("@res_agreement_id", m.ResAgreementId), Db.P("@academic_id", CurrentUserId)))
                return RedirectToAction(nameof(Create));
        }
        else FormInvalid();

        ViewBag.Agreements = Lookups.ActiveResearchAgreements();
        return View(m);
    }

    // b) a partner professor joins a project with a role
    [Authorize(Roles = Roles.PartnerProfessor)]
    [HttpGet]
    public IActionResult Join()
    {
        ViewBag.Projects = Lookups.OpenResearchProjects();
        return View(new JoinProjectViewModel());
    }

    [Authorize(Roles = Roles.PartnerProfessor)]
    [HttpPost]
    public IActionResult Join(JoinProjectViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("JoinResearchProject",
                    Db.P("@partner_prof_id", CurrentUserId), Db.P("@project_id", m.ProjectId), Db.P("@role", m.Role)))
                return RedirectToAction(nameof(MyProjects));
        }
        else FormInvalid();

        ViewBag.Projects = Lookups.OpenResearchProjects();
        return View(m);
    }

    // c) the projects a partner professor takes part in
    [Authorize(Roles = Roles.PartnerProfessor)]
    public IActionResult MyProjects() =>
        View(ReadTable("SELECT * FROM dbo.ViewMyResearchProjects(@partner_prof_id) ORDER BY start_date DESC",
            Db.P("@partner_prof_id", CurrentUserId)));
}
