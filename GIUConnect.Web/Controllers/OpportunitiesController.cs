using GIUConnect.Web.Data;
using GIUConnect.Web.Helpers;
using GIUConnect.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace GIUConnect.Web.Controllers;

/// <summary>
/// Component 3 - Opportunities: program coordinators create short programs and add eligible
/// programs, topic providers submit thesis topics, students browse / view / apply.
/// </summary>
public class OpportunitiesController : AppController
{
    /// <summary>Opportunity types used by BrowseOpenOpportunities (value, label).</summary>
    public static readonly (string Value, string Label)[] Types =
    {
        ("All", "All types"),
        ("ShortProgram", "Short programs"),
        ("MobilityProgram", "Mobility programs"),
        ("ThesisTopic", "Thesis topics"),
        ("IndustryPlacement", "Industry placements")
    };

    public OpportunitiesController(Db db, Lookups lookups) : base(db, lookups) { }

    // ================================================================== Student

    // a) browse open opportunities of a given type
    [Authorize(Roles = Roles.Student)]
    public IActionResult Browse(string type = "All")
    {
        if (!Types.Any(t => t.Value == type))
            type = "All";
        ViewBag.Type = type;
        return View(ReadTable("SELECT * FROM dbo.BrowseOpenOpportunities(@type) ORDER BY closing_date",
            Db.P("@type", type)));
    }

    // c) only the open opportunities I am eligible for
    [Authorize(Roles = Roles.Student)]
    public IActionResult Eligible() =>
        View(ReadTable("SELECT * FROM dbo.ViewEligibleOpportunities(@student_id) ORDER BY closing_date",
            Db.P("@student_id", CurrentUserId)));

    // b) full details of an opportunity incl. requirements (any logged-in user may read them)
    public IActionResult Details(int id)
    {
        var details = ReadTable("SELECT * FROM dbo.ViewOpportunityDetails(@opp_id)", Db.P("@opp_id", id));
        if (details.Rows.Count == 0)
        {
            Error("This opportunity does not exist. Choose an opportunity from the list.");
            return RedirectToAction("Index", "Dashboard");
        }

        if (User.IsInRole(Roles.Student))
        {
            // eligibility (CheckEligibility), what is missing (ViewMissingRequirements) and my application, if any
            ViewBag.Eligible = Convert.ToBoolean(Db.Scalar("SELECT dbo.CheckEligibility(@student_id, @opp_id)",
                Db.P("@student_id", CurrentUserId), Db.P("@opp_id", id)));
            ViewBag.Missing = ReadTable("SELECT * FROM dbo.ViewMissingRequirements(@student_id, @opp_id)",
                Db.P("@student_id", CurrentUserId), Db.P("@opp_id", id));
            ViewBag.MyApplication = ReadTable("SELECT * FROM dbo.ViewMyApplications(@student_id) WHERE opp_id = @opp_id",
                Db.P("@student_id", CurrentUserId), Db.P("@opp_id", id));
        }
        return View(details.Rows[0]);
    }

    // d) apply to an opportunity
    [Authorize(Roles = Roles.Student)]
    [HttpPost]
    public IActionResult Apply(int oppId, string? info)
    {
        if (info != null && info.Length > 500)
        {
            Error("Your motivation text is longer than 500 characters. Shorten it and apply again.");
            return RedirectToAction(nameof(Details), new { id = oppId });
        }

        if (RunProc("SubmitApplication",
                Db.P("@student_id", CurrentUserId), Db.P("@opp_id", oppId), Db.P("@info", info)))
            return RedirectToAction("Index", "Applications");

        return RedirectToAction(nameof(Details), new { id = oppId });
    }

    // ================================================================== Program Coordinator

    /// <summary>All opportunities, with links to details, applications and eligible programs.</summary>
    [Authorize(Roles = Roles.ProgramCoordinator)]
    public IActionResult Manage() => View(Lookups.OpportunityTable());

    // a) CreateShortProgram
    [Authorize(Roles = Roles.ProgramCoordinator)]
    [HttpGet]
    public IActionResult CreateShortProgram()
    {
        FillShortProgramDropdowns();
        return View(new ShortProgramViewModel { AppOpenDate = DateTime.Today, AppCloseDate = DateTime.Today.AddDays(30) });
    }

    [Authorize(Roles = Roles.ProgramCoordinator)]
    [HttpPost]
    public IActionResult CreateShortProgram(ShortProgramViewModel m)
    {
        if (ModelState.IsValid)
        {
            try
            {
                var result = Db.ExecProc("CreateShortProgram",
                    Db.P("@title", m.Title), Db.P("@description", m.Description),
                    Db.P("@app_open_date", m.AppOpenDate), Db.P("@app_close_date", m.AppCloseDate),
                    Db.P("@capacity", m.Capacity), Db.P("@location_mode", m.LocationMode),
                    Db.P("@agreement_id", m.AgreementId), Db.P("@duration", m.Duration),
                    Db.P("@location", m.Location), Db.P("@hosting_arrangements", m.HostingArrangements),
                    Db.P("@host_uni_id", m.HostUniId));
                Success(result.Message + " Next: add the programs that are eligible for it.");
                return RedirectToAction(nameof(AddEligibleProgram), new { oppId = result.NewId });
            }
            catch (Microsoft.Data.SqlClient.SqlException ex)
            {
                Error(Db.FriendlyError(ex));
            }
        }
        else FormInvalid();

        FillShortProgramDropdowns();
        return View(m);
    }

    private void FillShortProgramDropdowns()
    {
        ViewBag.Agreements = Lookups.ActiveAgreements();
        ViewBag.Universities = Lookups.PartnerUniversities();
    }

    // b) AddEligibleProgram
    [Authorize(Roles = Roles.ProgramCoordinator)]
    [HttpGet]
    public IActionResult AddEligibleProgram(int? oppId)
    {
        FillEligibleDropdowns();
        return View(new EligibleProgramViewModel { OppId = oppId });
    }

    [Authorize(Roles = Roles.ProgramCoordinator)]
    [HttpPost]
    public IActionResult AddEligibleProgram(EligibleProgramViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("AddEligibleProgram", Db.P("@opp_id", m.OppId), Db.P("@program_id", m.ProgramId)))
                return RedirectToAction(nameof(AddEligibleProgram), new { oppId = m.OppId });
        }
        else FormInvalid();

        FillEligibleDropdowns();
        return View(m);
    }

    private void FillEligibleDropdowns()
    {
        ViewBag.Opportunities = Lookups.Opportunities();
        ViewBag.Programs = Lookups.Programs();
    }

    // ================================================================== Topic Provider

    // c) SubmitThesisTopic  (+ the list of topics I submitted: ViewMySubmittedTopics)
    [Authorize(Roles = Roles.TopicProvider)]
    [HttpGet]
    public IActionResult SubmitThesis()
    {
        FillThesisDropdowns();
        var model = new ThesisTopicViewModel { AppOpenDate = DateTime.Today, AppCloseDate = DateTime.Today.AddDays(30), Capacity = 1 };
        if (User.IsInRole(Roles.GIUAcademic))
            model.SupervisorId = CurrentUserId;   // a GIU academic usually supervises their own topic
        return View(model);
    }

    [Authorize(Roles = Roles.TopicProvider)]
    [HttpPost]
    public IActionResult SubmitThesis(ThesisTopicViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("SubmitThesisTopic",
                    Db.P("@provider_id", CurrentUserId), Db.P("@title", m.Title), Db.P("@description", m.Description),
                    Db.P("@app_open_date", m.AppOpenDate), Db.P("@app_close_date", m.AppCloseDate),
                    Db.P("@capacity", m.Capacity), Db.P("@location_mode", m.LocationMode),
                    Db.P("@agreement_id", m.AgreementId), Db.P("@expected_outcomes", m.ExpectedOutcomes),
                    Db.P("@funding_info", m.FundingInfo), Db.P("@travel_info", m.TravelInfo),
                    Db.P("@accommodation_info", m.AccommodationInfo),
                    Db.P("@supervisor_id", m.SupervisorId), Db.P("@co_supervisor_id", m.CoSupervisorId)))
                return RedirectToAction(nameof(SubmitThesis));
        }
        else FormInvalid();

        FillThesisDropdowns();
        return View(m);
    }

    private void FillThesisDropdowns()
    {
        ViewBag.Academics = Lookups.GIUAcademics();
        ViewBag.Professors = Lookups.PartnerProfessors();
        ViewBag.Agreements = Lookups.ActiveAgreements();
        ViewBag.MyTopics = ReadTable("SELECT * FROM dbo.ViewMySubmittedTopics(@provider_id) ORDER BY opp_id DESC",
            Db.P("@provider_id", CurrentUserId));
    }
}
