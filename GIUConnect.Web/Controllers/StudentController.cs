using GIUConnect.Web.Data;
using GIUConnect.Web.Helpers;
using GIUConnect.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace GIUConnect.Web.Controllers;

/// <summary>Component 1 - Student profiles. The student is always the logged-in user.</summary>
[Authorize(Roles = Roles.Student)]
public class StudentController : AppController
{
    public StudentController(Db db, Lookups lookups) : base(db, lookups) { }

    // a) view my profile incl. program, department and faculty  (+ forms for b, c, d)
    [HttpGet]
    public IActionResult Profile()
    {
        var profile = ReadTable("SELECT * FROM dbo.ViewMyProfile(@person_id)", Db.P("@person_id", CurrentUserId));
        ViewBag.Fields = ReadTable("SELECT * FROM dbo.ViewMyFields(@person_id)", Db.P("@person_id", CurrentUserId));
        ViewBag.CompletedCourses = Lookups.CompletedCourses(CurrentUserId);
        ViewBag.MySkills = Lookups.StudentSkills(CurrentUserId);
        ViewBag.Courses = Lookups.Courses();
        ViewBag.Skills = Lookups.Skills();

        var edit = new UpdateStudentProfileViewModel();
        if (profile.Rows.Count > 0)
        {
            var r = profile.Rows[0];
            edit.CurrentSemester = Convert.ToInt32(r["current_semester"]);
            edit.LanguageLevel = r["language_level"] as string;
            edit.Cv = r["cv"] as string;
        }
        ViewBag.Edit = edit;
        return View(profile);
    }

    // b) update current semester, language level and CV
    [HttpPost]
    public IActionResult UpdateProfile(UpdateStudentProfileViewModel m)
    {
        if (!ModelState.IsValid)
            FormInvalid();
        else
            RunProc("UpdateStudentProfile",
                Db.P("@person_id", CurrentUserId), Db.P("@current_semester", m.CurrentSemester),
                Db.P("@language_level", string.IsNullOrEmpty(m.LanguageLevel) ? null : m.LanguageLevel),
                Db.P("@cv", m.Cv));
        return RedirectToAction(nameof(Profile));
    }

    // c) record a completed course
    [HttpPost]
    public IActionResult AddCompletedCourse(int? courseId)
    {
        if (courseId == null)
            Error("Choose a course from the list first.");
        else
            RunProc("AddCompletedCourse", Db.P("@student_id", CurrentUserId), Db.P("@course_id", courseId));
        return RedirectToAction(nameof(Profile));
    }

    // d) record a skill
    [HttpPost]
    public IActionResult AddSkill(int? skillId)
    {
        if (skillId == null)
            Error("Choose a skill from the list first.");
        else
            RunProc("AddMySkill", Db.P("@student_id", CurrentUserId), Db.P("@skill_id", skillId));
        return RedirectToAction(nameof(Profile));
    }
}
