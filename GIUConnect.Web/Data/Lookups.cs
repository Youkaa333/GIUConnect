using System.Data;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace GIUConnect.Web.Data;

/// <summary>
/// Read-only queries used ONLY to fill dropdown lists and pick lists, so that users choose
/// from the database instead of typing ids (Milestone 3 UI rule b).
/// They never change data and contain no business logic: every action (insert / update /
/// decision) goes through a Milestone 2 stored procedure via Db.ExecProc.
/// </summary>
public class Lookups
{
    private readonly Db _db;

    public Lookups(Db db) => _db = db;

    /// <summary>Runs a query whose first column is the value and second column the text.</summary>
    private List<SelectListItem> List(string sql, params Microsoft.Data.SqlClient.SqlParameter[] parameters)
    {
        var table = _db.Query(sql, parameters);
        return table.Rows.Cast<DataRow>()
            .Select(r => new SelectListItem(r[1].ToString(), r[0].ToString()))
            .ToList();
    }

    // ---------------- GIU catalogue ----------------
    public List<SelectListItem> Faculties() =>
        List("SELECT faculty_id, name FROM Faculty ORDER BY name");

    public List<SelectListItem> Departments() =>
        List(@"SELECT d.dept_id, d.name + ' (' + f.name + ')'
               FROM Department d JOIN Faculty f ON f.faculty_id = d.faculty_id ORDER BY d.name");

    public List<SelectListItem> Programs() =>
        List("SELECT program_id, name + ' - ' + degree_level FROM Program ORDER BY name");

    public List<SelectListItem> Courses() =>
        List("SELECT course_id, code + ' ' + title FROM Course ORDER BY code");

    public List<SelectListItem> Skills() =>
        List("SELECT skill_id, name + ISNULL(' (' + category + ')', '') FROM Skill ORDER BY name");

    public List<SelectListItem> Fields() =>
        List("SELECT field_id, name FROM Field ORDER BY name");

    // ---------------- partners ----------------
    public List<SelectListItem> PartnerUniversities() =>
        List("SELECT uni_id, name + ' (' + country + ')' FROM PartnerUniversity ORDER BY name");

    public List<SelectListItem> PartnerDepartments() =>
        List(@"SELECT pd.pdept_id, pd.name + ' - ' + pu.name
               FROM PartnerDepartment pd JOIN PartnerUniversity pu ON pu.uni_id = pd.partner_uni_id
               ORDER BY pu.name, pd.name");

    public List<SelectListItem> PartnerProfessors() =>
        List(@"SELECT pp.person_id, p.full_name + ' - ' + pu.name
               FROM PartnerProfessor pp
               JOIN Person p ON p.person_id = pp.person_id
               JOIN PartnerDepartment pd ON pd.pdept_id = pp.pdept_id
               JOIN PartnerUniversity pu ON pu.uni_id = pd.partner_uni_id
               ORDER BY p.full_name");

    public List<SelectListItem> GIUAcademics() =>
        List(@"SELECT g.person_id, p.full_name + ' - ' + d.name
               FROM GIUAcademic g JOIN Person p ON p.person_id = g.person_id
               JOIN Department d ON d.dept_id = g.dept_id ORDER BY p.full_name");

    // ---------------- agreements ----------------
    public List<SelectListItem> Agreements() =>
        List(@"SELECT a.agreement_id, a.title + ' [' + a.agreement_type + ', ' + a.status + ']'
               FROM CooperationAgreement a ORDER BY a.title");

    public List<SelectListItem> ActiveAgreements() =>
        List(@"SELECT agreement_id, title + ' [' + agreement_type + ']'
               FROM CooperationAgreement WHERE status = 'Active' ORDER BY title");

    public List<SelectListItem> ActiveResearchAgreements() =>
        List(@"SELECT agreement_id, title FROM CooperationAgreement
               WHERE status = 'Active' AND agreement_type = 'Research' ORDER BY title");

    /// <summary>Active agreements with the partner professor's own university (for RequestVisit).</summary>
    public List<SelectListItem> ActiveAgreementsOfProfessor(int partnerProfId) =>
        List(@"SELECT a.agreement_id, a.title + ' [' + a.agreement_type + ', until ' + CONVERT(VARCHAR(10), a.end_date, 23) + ']'
               FROM CooperationAgreement a
               JOIN PartnerDepartment pd ON pd.partner_uni_id = a.partner_uni_id
               JOIN PartnerProfessor pp ON pp.pdept_id = pd.pdept_id
               WHERE pp.person_id = @me AND a.status = 'Active' ORDER BY a.title",
             Db.P("@me", partnerProfId));

    /// <summary>All agreements as a table (agreement list page of the cooperation coordinator).</summary>
    public DataTable AgreementTable() =>
        _db.Query(@"SELECT a.agreement_id, a.title, pu.name AS partner_university, a.agreement_type AS type,
                           a.start_date, a.end_date, a.status, p.full_name AS coordinator
                    FROM CooperationAgreement a
                    JOIN PartnerUniversity pu ON pu.uni_id = a.partner_uni_id
                    JOIN Person p ON p.person_id = a.coordinator_id
                    ORDER BY a.end_date");

    // ---------------- opportunities ----------------
    public List<SelectListItem> Opportunities() =>
        List(@"SELECT opp_id, title + ' [' + ISNULL(opp_type, 'General') + ', ' + status + ']'
               FROM Opportunity ORDER BY title");

    /// <summary>All opportunities as a table (management page of the program coordinator).</summary>
    public DataTable OpportunityTable() =>
        _db.Query(@"SELECT o.opp_id, o.title, ISNULL(o.opp_type, 'General') AS type, o.status,
                           o.app_open_date, o.app_close_date, o.capacity,
                           (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id) AS applications
                    FROM Opportunity o ORDER BY o.app_close_date DESC");

    // ---------------- visits and projects ----------------
    /// <summary>Visits of one partner professor (so they can only pick their own visits).</summary>
    public DataTable VisitsOfProfessor(int partnerProfId) =>
        _db.Query(@"SELECT v.visit_id, f.name AS host_faculty, v.start_date, v.end_date, v.status, v.purpose,
                           p.full_name AS coordinator
                    FROM ProfessorVisit v
                    JOIN Faculty f ON f.faculty_id = v.host_faculty_id
                    JOIN Person p ON p.person_id = v.coordinator_id
                    WHERE v.partner_prof_id = @me ORDER BY v.start_date DESC",
                  Db.P("@me", partnerProfId));

    /// <summary>Header of a visit, used to check that the logged-in user may see its agenda.</summary>
    public DataRow? VisitHeader(int visitId)
    {
        var t = _db.Query(@"SELECT v.visit_id, v.partner_prof_id, v.coordinator_id, pr.full_name AS professor,
                                   f.name AS host_faculty, v.start_date, v.end_date, v.status, v.purpose
                            FROM ProfessorVisit v
                            JOIN Person pr ON pr.person_id = v.partner_prof_id
                            JOIN Faculty f ON f.faculty_id = v.host_faculty_id
                            WHERE v.visit_id = @id", Db.P("@id", visitId));
        return t.Rows.Count > 0 ? t.Rows[0] : null;
    }

    /// <summary>Research projects that can still be joined.</summary>
    public List<SelectListItem> OpenResearchProjects() =>
        List(@"SELECT rp.project_id, rp.title + ' (PI: ' + p.full_name + ', ' + rp.status + ')'
               FROM ResearchProject rp JOIN Person p ON p.person_id = rp.pi_id
               WHERE rp.status IN ('Planned', 'Active') ORDER BY rp.title");

    // ---------------- people ----------------
    public List<SelectListItem> Persons() =>
        List("SELECT person_id, full_name + ' <' + email + '>' FROM Person ORDER BY full_name");

    /// <summary>Person search for the admin's person list.</summary>
    public DataTable PersonTable(string? search) =>
        _db.Query(@"SELECT p.person_id, p.full_name, p.email, p.account_status,
                           (SELECT STRING_AGG(r.role_name, ', ') FROM PersonRoleView r WHERE r.person_id = p.person_id) AS roles
                    FROM Person p
                    WHERE @q IS NULL OR p.full_name LIKE '%' + @q + '%' OR p.email LIKE '%' + @q + '%'
                    ORDER BY p.full_name",
                  Db.P("@q", string.IsNullOrWhiteSpace(search) ? null : search.Trim()));

    /// <summary>Courses and skills already recorded by a student (shown on the profile page).</summary>
    public DataTable CompletedCourses(int studentId) =>
        _db.Query(@"SELECT c.code, c.title, c.credit_hours FROM StudentCompletedCourse sc
                    JOIN Course c ON c.course_id = sc.course_id WHERE sc.student_id = @me ORDER BY c.code",
                  Db.P("@me", studentId));

    public DataTable StudentSkills(int studentId) =>
        _db.Query(@"SELECT s.name, s.category FROM StudentSkill ss
                    JOIN Skill s ON s.skill_id = ss.skill_id WHERE ss.student_id = @me ORDER BY s.name",
                  Db.P("@me", studentId));
}
