namespace GIUConnect.Web.Helpers;

/// <summary>
/// Role names stored as claims after login. They are exactly the role names
/// returned by the UserLogin procedure (one per subtype/role table).
/// </summary>
public static class Roles
{
    public const string SystemAdmin = "SystemAdmin";
    public const string Student = "Student";
    public const string GIUAcademic = "GIUAcademic";
    public const string CooperationCoordinator = "CooperationCoordinator";
    public const string ProgramCoordinator = "ProgramCoordinator";
    public const string PartnerProfessor = "PartnerProfessor";
    public const string CompanyRepresentative = "CompanyRepresentative";
    public const string TopicProvider = "TopicProvider";
    public const string Interviewer = "Interviewer";

    /// <summary>Readable name of a role for the UI.</summary>
    public static string Display(string role) => role switch
    {
        SystemAdmin => "System Admin",
        GIUAcademic => "GIU Academic",
        CooperationCoordinator => "Cooperation Coordinator",
        ProgramCoordinator => "Program Coordinator",
        PartnerProfessor => "Partner Professor",
        CompanyRepresentative => "Company Representative",
        TopicProvider => "Topic Provider",
        _ => role
    };
}
