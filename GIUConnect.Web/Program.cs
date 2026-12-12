using GIUConnect.Web.Data;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Mvc;

var builder = WebApplication.CreateBuilder(args);

// MVC with controllers + Razor views.
// AutoValidateAntiforgeryToken: every POST form must carry the anti-forgery token
// (the <form asp-action=...> tag helper adds it automatically).
builder.Services.AddControllersWithViews(options =>
    options.Filters.Add(new AutoValidateAntiforgeryTokenAttribute()));

// Db only keeps the connection string and opens a new SqlConnection per call,
// so one shared instance is enough. Lookups fills the dropdown lists.
builder.Services.AddSingleton<Db>();
builder.Services.AddSingleton<Lookups>();

// Cookie authentication: after a successful login (UserLogin procedure) the user's
// id, name and roles are stored as claims in an encrypted cookie.
builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        options.LoginPath = "/Account/Login";
        options.LogoutPath = "/Account/Logout";
        options.AccessDeniedPath = "/Account/AccessDenied";
        options.ExpireTimeSpan = TimeSpan.FromHours(8);
        options.SlidingExpiration = true;
    });
builder.Services.AddAuthorization();

var app = builder.Build();

// Friendly error page for unexpected errors - also in Development (F5 in Visual Studio),
// so that users never see a stack trace. Expected database errors are already caught in
// the controllers and shown as red alerts.
app.UseExceptionHandler("/Dashboard/Error");
if (!app.Environment.IsDevelopment())
    app.UseHsts();

app.UseHttpsRedirection();
app.UseStaticFiles();          // serves wwwroot (css, js, uploaded profile pictures)
app.UseRouting();
app.UseAuthentication();
app.UseAuthorization();

// The home page is the role-specific dashboard (it redirects to the login page when not logged in).
app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Dashboard}/{action=Index}/{id?}");

app.Run();
