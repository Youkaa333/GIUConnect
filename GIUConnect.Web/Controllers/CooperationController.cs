using GIUConnect.Web.Data;
using GIUConnect.Web.Helpers;
using GIUConnect.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace GIUConnect.Web.Controllers;

/// <summary>Component 2 - Cooperation agreements (Cooperation Coordinator).</summary>
[Authorize(Roles = Roles.CooperationCoordinator)]
public class CooperationController : AppController
{
    public CooperationController(Db db, Lookups lookups) : base(db, lookups) { }

    /// <summary>List of all agreements with links to the actions.</summary>
    public IActionResult Index() => View(Lookups.AgreementTable());

    // ------------------------------------------------------------------ a) CreateMobilityAgreement
    [HttpGet]
    public IActionResult CreateMobility()
    {
        ViewBag.Universities = Lookups.PartnerUniversities();
        return View(new CreateMobilityAgreementViewModel
        {
            StartDate = DateTime.Today,
            EndDate = DateTime.Today.AddYears(2)
        });
    }

    [HttpPost]
    public IActionResult CreateMobility(CreateMobilityAgreementViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("CreateMobilityAgreement",
                    Db.P("@title", m.Title), Db.P("@scope", m.Scope),
                    Db.P("@start_date", m.StartDate), Db.P("@end_date", m.EndDate),
                    Db.P("@partner_uni_id", m.PartnerUniId),
                    Db.P("@coordinator_id", CurrentUserId),            // the logged-in coordinator
                    Db.P("@exchange_terms", m.ExchangeTerms), Db.P("@double_degree_terms", m.DoubleDegreeTerms),
                    Db.P("@seat_quota", m.SeatQuota), Db.P("@tuition_arrangement", m.TuitionArrangement)))
                return RedirectToAction(nameof(Index));
        }
        else FormInvalid();

        ViewBag.Universities = Lookups.PartnerUniversities();
        return View(m);
    }

    // ------------------------------------------------------------------ b) UpdateAgreementStatus
    [HttpGet]
    public IActionResult UpdateStatus(int? id)
    {
        ViewBag.Agreements = Lookups.Agreements();
        return View(new UpdateAgreementStatusViewModel { AgreementId = id });
    }

    [HttpPost]
    public IActionResult UpdateStatus(UpdateAgreementStatusViewModel m)
    {
        if (ModelState.IsValid)
        {
            if (RunProc("UpdateAgreementStatus", Db.P("@agreement_id", m.AgreementId), Db.P("@status", m.Status)))
                return RedirectToAction(nameof(Index));
        }
        else FormInvalid();

        ViewBag.Agreements = Lookups.Agreements();
        return View(m);
    }

    // ------------------------------------------------------------------ c) GetExpiringAgreements
    [HttpGet]
    public IActionResult Expiring(int days = 60)
    {
        if (days < 0 || days > 3650)
        {
            Error("The number of days must be between 0 and 3650.");
            days = 60;
        }
        ViewBag.Days = days;
        return View(ReadTable("SELECT * FROM dbo.GetExpiringAgreements(@days_ahead) ORDER BY days_remaining",
            Db.P("@days_ahead", days)));
    }

    // ------------------------------------------------------------------ d) ViewPartnerHistory
    [HttpGet]
    public IActionResult PartnerHistory(int? uniId)
    {
        ViewBag.Universities = Lookups.PartnerUniversities();
        ViewBag.UniId = uniId;
        if (uniId == null)
            return View(model: null);
        return View(ReadTable("SELECT * FROM dbo.ViewPartnerHistory(@partner_uni_id) ORDER BY agreement_id, start_date",
            Db.P("@partner_uni_id", uniId)));
    }
}
