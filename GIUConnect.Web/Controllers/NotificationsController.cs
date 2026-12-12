using GIUConnect.Web.Data;
using Microsoft.AspNetCore.Mvc;

namespace GIUConnect.Web.Controllers;

/// <summary>Component 5 - Notifications: every logged-in user sees only their own notifications.</summary>
public class NotificationsController : AppController
{
    public NotificationsController(Db db, Lookups lookups) : base(db, lookups) { }

    public IActionResult Index(bool unreadOnly = false)
    {
        ViewBag.UnreadOnly = unreadOnly;
        return View(ReadTable("SELECT * FROM dbo.ViewMyNotifications(@recipient_id, @unread_only) ORDER BY created_at DESC",
            Db.P("@recipient_id", CurrentUserId), Db.P("@unread_only", unreadOnly)));
    }

    [HttpPost]
    public IActionResult MarkRead(int notifId, bool unreadOnly = false)
    {
        RunProc("MarkNotificationRead", Db.P("@notif_id", notifId), Db.P("@recipient_id", CurrentUserId));
        return RedirectToAction(nameof(Index), new { unreadOnly });
    }

    [HttpPost]
    public IActionResult MarkAllRead()
    {
        RunProc("MarkAllNotificationsRead", Db.P("@recipient_id", CurrentUserId));
        return RedirectToAction(nameof(Index));
    }
}
