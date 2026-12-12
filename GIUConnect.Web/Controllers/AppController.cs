using System.Data;
using System.Security.Claims;
using GIUConnect.Web.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GIUConnect.Web.Controllers;

/// <summary>
/// Base class of every controller. Only logged-in users may use it ([Authorize]);
/// each controller/action narrows this further with [Authorize(Roles = ...)].
/// </summary>
[Authorize]
public abstract class AppController : Controller
{
    protected readonly Db Db;
    protected readonly Lookups Lookups;

    protected AppController(Db db, Lookups lookups)
    {
        Db = db;
        Lookups = lookups;
    }

    /// <summary>
    /// person_id of the logged-in user, read from the authentication cookie.
    /// "My ..." pages always use this value, never an id typed in a form or the URL.
    /// </summary>
    protected int CurrentUserId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

    /// <summary>Green alert (shown by Views/Shared/_Alerts.cshtml).</summary>
    protected void Success(string message) => TempData["Success"] = message;

    /// <summary>Red alert (shown by Views/Shared/_Alerts.cshtml).</summary>
    protected void Error(string message) => TempData["Error"] = message;

    /// <summary>
    /// Runs a stored procedure. On success its confirmation message becomes a green alert;
    /// on failure the reason from the database (THROW message) becomes a red alert.
    /// Returns true when the procedure succeeded.
    /// </summary>
    protected bool RunProc(string procedureName, params SqlParameter[] parameters)
    {
        try
        {
            var result = Db.ExecProc(procedureName, parameters);
            Success(result.Message);
            return true;
        }
        catch (SqlException ex)
        {
            Error(Db.FriendlyError(ex));
            return false;
        }
    }

    /// <summary>
    /// Reads rows from a function (SELECT * FROM dbo.Fn(...)). If the database fails,
    /// a red alert is shown and an empty table is returned so the page still renders.
    /// </summary>
    protected DataTable ReadTable(string sql, params SqlParameter[] parameters)
    {
        try
        {
            return Db.Query(sql, parameters);
        }
        catch (SqlException ex)
        {
            Error(Db.FriendlyError(ex));
            return new DataTable();
        }
    }

    /// <summary>Shows a red alert asking the user to fix the highlighted form fields.</summary>
    protected void FormInvalid() =>
        Error("Some fields are missing or invalid. Correct the fields marked in red and submit again.");
}
