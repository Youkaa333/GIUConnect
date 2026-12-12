using GIUConnect.Web.Data;
using GIUConnect.Web.Helpers;
using GIUConnect.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace GIUConnect.Web.Controllers;

/// <summary>Component 2 - Professor visits (Cooperation Coordinator and Partner Professor).</summary>
public class VisitsController : AppController
{
    public VisitsController(Db db, Lookups lookups) : base(db, lookups) { }

    // ================================================================== Cooperation Coordinator

    /// <summary>Visits I coordinate (ViewMyCoordinatedVisits).</summary>
    [Authorize(Roles = Roles.CooperationCoordinator)]
    public IActionResult Index() =>
        View(ReadTable("SELECT * FROM dbo.ViewMyCoordinatedVisits(@coordinator_id) ORDER BY start_date DESC",
            Db.P("@coordinator_id", CurrentUserId)));

    // a) ScheduleProfessorVisit
    [Authorize(Roles = Roles.CooperationCoordinator)]
    [HttpGet]
    public IActionResult Schedule()
    {
        FillScheduleDropdowns();
        return View(new ScheduleVisitViewModel { StartDate = DateTime.Today.AddDays(14), EndDate = DateTime.Today.AddDays(18) });
    }

    [Authorize(Roles = Roles.CooperationCoordinator)]
    [HttpPost]
    public IActionResult Schedule(ScheduleVisitViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("ScheduleProfessorVisit",
                    Db.P("@partner_prof_id", m.PartnerProfId), Db.P("@host_faculty_id", m.HostFacultyId),
                    Db.P("@coordinator_id", CurrentUserId), Db.P("@agreement_id", m.AgreementId),
                    Db.P("@start_date", m.StartDate), Db.P("@end_date", m.EndDate),
                    Db.P("@purpose", m.Purpose), Db.P("@travel_arr", m.TravelArr),
                    Db.P("@accommodation_arr", m.AccommodationArr)))
                return RedirectToAction(nameof(Index));
        }
        else FormInvalid();

        FillScheduleDropdowns();
        return View(m);
    }

    private void FillScheduleDropdowns()
    {
        ViewBag.Professors = Lookups.PartnerProfessors();
        ViewBag.Faculties = Lookups.Faculties();
        ViewBag.Agreements = Lookups.ActiveAgreements();
    }

    // b) AddAgendaItem - only to visits I coordinate
    [Authorize(Roles = Roles.CooperationCoordinator)]
    [HttpGet]
    public IActionResult AddAgendaItem(int? visitId)
    {
        ViewBag.Visits = MyCoordinatedVisitsList();
        return View(new AgendaItemViewModel { VisitId = visitId });
    }

    [Authorize(Roles = Roles.CooperationCoordinator)]
    [HttpPost]
    public IActionResult AddAgendaItem(AgendaItemViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("AddAgendaItem",
                    Db.P("@visit_id", m.VisitId), Db.P("@activity_type", m.ActivityType), Db.P("@title", m.Title),
                    Db.P("@date_time", m.When), Db.P("@location", m.Location), Db.P("@audience", m.Audience)))
                return RedirectToAction(nameof(Agenda), new { id = m.VisitId });
        }
        else FormInvalid();

        ViewBag.Visits = MyCoordinatedVisitsList();
        return View(m);
    }

    /// <summary>Dropdown of the visits coordinated by the logged-in coordinator.</summary>
    private List<SelectListItem> MyCoordinatedVisitsList()
    {
        var visits = ReadTable("SELECT * FROM dbo.ViewMyCoordinatedVisits(@coordinator_id) ORDER BY start_date DESC",
            Db.P("@coordinator_id", CurrentUserId));
        return visits.Rows.Cast<System.Data.DataRow>()
            .Select(r => new SelectListItem(
                $"#{r["visit_id"]} {r["visiting_professor"]} ({Ui.Format(r["start_date"])} to {Ui.Format(r["end_date"])}, {r["status"]})",
                r["visit_id"].ToString()))
            .ToList();
    }

    // ================================================================== Partner Professor

    /// <summary>My visits (I can only pick my own visits to see their agenda).</summary>
    [Authorize(Roles = Roles.PartnerProfessor)]
    public IActionResult MyVisits() => View(Lookups.VisitsOfProfessor(CurrentUserId));

    // c) RequestVisit
    [Authorize(Roles = Roles.PartnerProfessor)]
    [HttpGet]
    public IActionResult RequestVisit()
    {
        FillRequestDropdowns();
        return View(new RequestVisitViewModel { StartDate = DateTime.Today.AddDays(30), EndDate = DateTime.Today.AddDays(34) });
    }

    [Authorize(Roles = Roles.PartnerProfessor)]
    [HttpPost]
    public IActionResult RequestVisit(RequestVisitViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("RequestVisit",
                    Db.P("@partner_prof_id", CurrentUserId), Db.P("@agreement_id", m.AgreementId),
                    Db.P("@host_faculty_id", m.HostFacultyId), Db.P("@start_date", m.StartDate),
                    Db.P("@end_date", m.EndDate), Db.P("@purpose", m.Purpose)))
                return RedirectToAction(nameof(MyVisits));
        }
        else FormInvalid();

        FillRequestDropdowns();
        return View(m);
    }

    private void FillRequestDropdowns()
    {
        ViewBag.Agreements = Lookups.ActiveAgreementsOfProfessor(CurrentUserId);
        ViewBag.Faculties = Lookups.Faculties();
    }

    // ================================================================== both roles

    /// <summary>
    /// d) ViewVisitAgenda. A partner professor may only open their own visits;
    /// a coordinator only the visits they coordinate.
    /// </summary>
    [Authorize(Roles = Roles.PartnerProfessor + "," + Roles.CooperationCoordinator)]
    public IActionResult Agenda(int id)
    {
        var visit = Lookups.VisitHeader(id);
        bool mine = visit != null &&
                    ((User.IsInRole(Roles.PartnerProfessor) && Convert.ToInt32(visit["partner_prof_id"]) == CurrentUserId) ||
                     (User.IsInRole(Roles.CooperationCoordinator) && Convert.ToInt32(visit["coordinator_id"]) == CurrentUserId));
        if (!mine)
        {
            Error("This visit is not one of your visits. Choose a visit from your list.");
            return User.IsInRole(Roles.PartnerProfessor) ? RedirectToAction(nameof(MyVisits)) : RedirectToAction(nameof(Index));
        }

        ViewBag.Visit = visit;
        return View(ReadTable("SELECT * FROM dbo.ViewVisitAgenda(@visit_id) ORDER BY seq_no", Db.P("@visit_id", id)));
    }
}
