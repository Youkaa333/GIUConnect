using GIUConnect.Web.Data;
using GIUConnect.Web.Helpers;
using GIUConnect.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace GIUConnect.Web.Controllers;

/// <summary>Component 4 - Interviews, decisions and participations.</summary>
public class SelectionController : AppController
{
    public SelectionController(Db db, Lookups lookups) : base(db, lookups) { }

    // ================================================================== Program Coordinator

    // a) all applications of an opportunity (with buttons for b, c and participations a)
    [Authorize(Roles = Roles.ProgramCoordinator)]
    public IActionResult Applications(int? oppId)
    {
        ViewBag.Opportunities = Lookups.Opportunities();
        ViewBag.OppId = oppId;
        if (oppId == null)
            return View(model: null);

        ViewBag.Remaining = Db.Scalar("SELECT dbo.GetRemainingCapacity(@opp_id)", Db.P("@opp_id", oppId));
        return View(ReadTable("SELECT * FROM dbo.ViewOpportunityApplications(@opp_id) ORDER BY application_date",
            Db.P("@opp_id", oppId)));
    }

    // b) schedule an interview
    [Authorize(Roles = Roles.ProgramCoordinator)]
    [HttpPost]
    public IActionResult ScheduleInterview(ScheduleInterviewViewModel m)
    {
        if (!ModelState.IsValid)
            Error("Choose a date, a time and a mode for the interview.");
        else
            RunProc("ScheduleInterview",
                Db.P("@app_id", m.AppId), Db.P("@date", m.Date), Db.P("@time", m.Time),
                Db.P("@location_mode", m.LocationMode));
        return RedirectToAction(nameof(Applications), new { oppId = m.OppId });
    }

    // c) accept or reject an application. When an acceptance is refused, DecideApplication
    //    explains why (opportunity full / student already holds an accepted thesis / quota used up).
    [Authorize(Roles = Roles.ProgramCoordinator)]
    [HttpPost]
    public IActionResult Decide(int appId, int oppId, string status)
    {
        RunProc("DecideApplication", Db.P("@app_id", appId), Db.P("@status", status));
        return RedirectToAction(nameof(Applications), new { oppId });
    }

    // participations a) create the participation record of an accepted application
    [Authorize(Roles = Roles.ProgramCoordinator)]
    [HttpGet]
    public IActionResult CreateParticipation(int appId, int oppId)
    {
        return View(new ParticipationViewModel
        {
            AppId = appId,
            OppId = oppId,
            StartDate = DateTime.Today.AddDays(30),
            EndDate = DateTime.Today.AddDays(150)
        });
    }

    [Authorize(Roles = Roles.ProgramCoordinator)]
    [HttpPost]
    public IActionResult CreateParticipation(ParticipationViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("CreateParticipation",
                    Db.P("@app_id", m.AppId), Db.P("@start_date", m.StartDate), Db.P("@end_date", m.EndDate)))
                return RedirectToAction(nameof(Applications), new { oppId = m.OppId });
        }
        else FormInvalid();

        return View(m);
    }

    // ================================================================== Student

    // d) my upcoming and past interviews (the view splits them using the "timing" column)
    [Authorize(Roles = Roles.Student)]
    public IActionResult MyInterviews() =>
        View(ReadTable("SELECT * FROM dbo.ViewMyInterviews(@student_id) ORDER BY interview_date, interview_time",
            Db.P("@student_id", CurrentUserId)));

    // participations b) my participations in short programs and mobilities
    [Authorize(Roles = Roles.Student)]
    public IActionResult MyParticipations() =>
        View(ReadTable("SELECT * FROM dbo.ViewMyParticipations(@student_id) ORDER BY start_date DESC",
            Db.P("@student_id", CurrentUserId)));
}
