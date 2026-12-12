using System.Data;
using System.Security.Claims;
using GIUConnect.Web.Data;
using GIUConnect.Web.Models;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GIUConnect.Web.Controllers;

/// <summary>
/// General component: login (c), logout (c), system admin self-registration (a),
/// plus the user's own profile page with the profile picture upload (bonus).
/// </summary>
public class AccountController : AppController
{
    private readonly IWebHostEnvironment _env;

    public AccountController(Db db, Lookups lookups, IWebHostEnvironment env) : base(db, lookups)
    {
        _env = env;
    }

    // ------------------------------------------------------------------ login
    [AllowAnonymous]
    [HttpGet]
    public IActionResult Login(string? returnUrl = null)
    {
        if (User.Identity?.IsAuthenticated == true)
            return RedirectToAction("Index", "Dashboard");
        return View(new LoginViewModel { ReturnUrl = returnUrl });
    }

    [AllowAnonymous]
    [HttpPost]
    public async Task<IActionResult> Login(LoginViewModel model)
    {
        if (!ModelState.IsValid)
        {
            FormInvalid();
            return View(model);
        }

        DataRow user;
        try
        {
            // UserLogin checks the password hash and refuses deactivated/suspended accounts
            var result = Db.ExecProc("UserLogin",
                Db.P("@email", model.Email.Trim()),
                Db.P("@password", model.Password));
            user = result.Table.Rows[0];
        }
        catch (SqlException ex)
        {
            Error(Db.FriendlyError(ex));
            return View(model);
        }

        // Build the claims that are stored in the authentication cookie
        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, user["person_id"].ToString()!),
            new(ClaimTypes.Name, user["full_name"].ToString()!),
            new(ClaimTypes.Email, user["email"].ToString()!)
        };
        if (user["profile_picture"] != DBNull.Value)
            claims.Add(new Claim("picture", user["profile_picture"].ToString()!));

        // one role claim per role (a person can have several roles)
        var roles = (user["roles"] as string ?? "")
            .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
        foreach (var role in roles)
            claims.Add(new Claim(ClaimTypes.Role, role));

        await SignInWithClaims(claims);
        Success($"Welcome, {user["full_name"]}!");

        if (!string.IsNullOrEmpty(model.ReturnUrl) && Url.IsLocalUrl(model.ReturnUrl))
            return Redirect(model.ReturnUrl);
        return RedirectToAction("Index", "Dashboard");
    }

    // ------------------------------------------------------------------ logout
    [HttpPost]
    public async Task<IActionResult> Logout()
    {
        await HttpContext.SignOutAsync(CookieAuthenticationDefaults.AuthenticationScheme);
        Success("You have been logged out.");
        return RedirectToAction(nameof(Login));
    }

    // ------------------------------------------------------------------ admin self-registration
    [AllowAnonymous]
    [HttpGet]
    public IActionResult Register() => View(new RegisterAdminViewModel());

    [AllowAnonymous]
    [HttpPost]
    public IActionResult Register(RegisterAdminViewModel model)
    {
        if (!ModelState.IsValid)
        {
            FormInvalid();
            return View(model);
        }

        bool ok = RunProc("RegisterSystemAdmin",
            Db.P("@full_name", model.FullName.Trim()),
            Db.P("@email", model.Email.Trim()),
            Db.P("@phone", model.Phone),
            Db.P("@password", model.Password));

        return ok ? RedirectToAction(nameof(Login)) : View(model);
    }

    [AllowAnonymous]
    public IActionResult AccessDenied() => View();

    // ------------------------------------------------------------------ my profile + picture
    [HttpGet]
    public IActionResult Profile()
    {
        // ViewPersonInfo returns the person's details and role-specific attributes
        var info = ReadTable("SELECT * FROM dbo.ViewPersonInfo(@id)", Db.P("@id", CurrentUserId));
        return View(info);
    }

    [HttpPost]
    public async Task<IActionResult> UploadPicture(IFormFile? photo)
    {
        var allowed = new[] { ".jpg", ".jpeg", ".png", ".gif", ".webp" };

        if (photo == null || photo.Length == 0)
        {
            Error("Choose an image file before clicking Upload.");
            return RedirectToAction(nameof(Profile));
        }
        var extension = Path.GetExtension(photo.FileName).ToLowerInvariant();
        if (!allowed.Contains(extension) || !photo.ContentType.StartsWith("image/"))
        {
            Error("Only image files (.jpg, .jpeg, .png, .gif, .webp) can be uploaded. Choose an image and try again.");
            return RedirectToAction(nameof(Profile));
        }
        if (photo.Length > 2 * 1024 * 1024)
        {
            Error("The image is larger than 2 MB. Choose a smaller image and try again.");
            return RedirectToAction(nameof(Profile));
        }

        // Save as wwwroot/uploads/profile-pictures/{personId}_{timestamp}.ext (the timestamp avoids browser caching)
        var folder = Path.Combine(_env.WebRootPath, "uploads", "profile-pictures");
        Directory.CreateDirectory(folder);
        foreach (var old in Directory.GetFiles(folder, $"{CurrentUserId}_*"))
            System.IO.File.Delete(old);

        var fileName = $"{CurrentUserId}_{DateTime.Now:yyyyMMddHHmmss}{extension}";
        await using (var stream = System.IO.File.Create(Path.Combine(folder, fileName)))
        {
            await photo.CopyToAsync(stream);
        }

        var webPath = "/uploads/profile-pictures/" + fileName;
        if (RunProc("SetProfilePicture", Db.P("@person_id", CurrentUserId), Db.P("@profile_picture", webPath)))
        {
            // refresh the cookie so the navbar shows the new picture
            var claims = User.Claims.Where(c => c.Type != "picture").ToList();
            claims.Add(new Claim("picture", webPath));
            await SignInWithClaims(claims);
        }
        return RedirectToAction(nameof(Profile));
    }

    private Task SignInWithClaims(IEnumerable<Claim> claims)
    {
        var identity = new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme);
        return HttpContext.SignInAsync(CookieAuthenticationDefaults.AuthenticationScheme, new ClaimsPrincipal(identity));
    }
}
