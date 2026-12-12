using System.Data;
using GIUConnect.Web.Data;
using GIUConnect.Web.Helpers;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GIUConnect.Web.Controllers;

/// <summary>Home page with role-specific cards, the two reporting dashboards of Component 5, and the error page.</summary>
public class DashboardController : AppController
{
    public DashboardController(Db db, Lookups lookups) : base(db, lookups) { }

    /// <summary>Role-specific home: the view shows one group of cards per role the user holds.</summary>
    public IActionResult Index()
    {
        if (User.IsInRole(Roles.SystemAdmin))
            ViewBag.UserStats = ReadTable("SELECT * FROM dbo.GetUserStatsByRole() ORDER BY role");
        return View();
    }

    // Component 5 dashboards a) partner universities dashboard
    [Authorize(Roles = Roles.CooperationCoordinator)]
    public IActionResult Partners() =>
        View(ReadTable("SELECT * FROM dbo.GetPartnerDashboard() ORDER BY partner_university"));

    // Component 5 dashboards b) fill rate of every open opportunity
    [Authorize(Roles = Roles.ProgramCoordinator)]
    public IActionResult FillRates() =>
        View(ReadTable("SELECT * FROM dbo.GetOpportunityFillRates() ORDER BY fill_percentage DESC"));

    /// <summary>Friendly error page for unexpected errors (never shows a stack trace).</summary>
    [AllowAnonymous]
    public IActionResult Error()
    {
        var error = HttpContext.Features.Get<IExceptionHandlerPathFeature>()?.Error;
        ViewBag.Message = error is SqlException sql
            ? Db.FriendlyError(sql)
            : "Something went wrong while loading this page. Go back and try again; if it keeps happening, contact a system admin.";
        return View();
    }
}
