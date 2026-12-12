using GIUConnect.Web.Data;
using GIUConnect.Web.Helpers;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace GIUConnect.Web.Controllers;

/// <summary>Component 3 - Student applications: view my applications (f) and withdraw a pending one (e).</summary>
[Authorize(Roles = Roles.Student)]
public class ApplicationsController : AppController
{
    public ApplicationsController(Db db, Lookups lookups) : base(db, lookups) { }

    // f) all my applications and their status
    public IActionResult Index() =>
        View(ReadTable("SELECT * FROM dbo.ViewMyApplications(@student_id) ORDER BY application_date DESC",
            Db.P("@student_id", CurrentUserId)));

    // e) withdraw an application that is still pending (the procedure checks it belongs to me)
    [HttpPost]
    public IActionResult Withdraw(int appId)
    {
        RunProc("WithdrawApplication", Db.P("@app_id", appId), Db.P("@student_id", CurrentUserId));
        return RedirectToAction(nameof(Index));
    }
}
