using System.ComponentModel.DataAnnotations;

namespace GIUConnect.Web.Models;

/// <summary>
/// One form for the four kinds of users an admin can add (General component b).
/// Common fields are always required; the role-specific fields are checked in Validate().
/// </summary>
public class AddUserViewModel : IValidatableObject
{
    [Required(ErrorMessage = "Choose the kind of user.")]
    public string Role { get; set; } = "Student";

    [Required(ErrorMessage = "Enter the full name.")]
    [StringLength(150)]
    [Display(Name = "Full name")]
    public string FullName { get; set; } = "";

    [Required(ErrorMessage = "Enter the email address.")]
    [EmailAddress(ErrorMessage = "Enter a valid email address, e.g. name@example.com.")]
    [StringLength(150)]
    public string Email { get; set; } = "";

    [StringLength(30)]
    [Phone(ErrorMessage = "Enter a valid phone number.")]
    public string? Phone { get; set; }

    [Required(ErrorMessage = "Choose a first password for the user.")]
    [StringLength(128, MinimumLength = 8, ErrorMessage = "The password must have at least 8 characters.")]
    [DataType(DataType.Password)]
    public string Password { get; set; } = "";

    // ----- Student -----
    [StringLength(20)]
    [Display(Name = "Student number")]
    public string? StudentNo { get; set; }

    [Range(1, 14, ErrorMessage = "The semester must be between 1 and 14.")]
    [Display(Name = "Current semester")]
    public int? CurrentSemester { get; set; }

    [Range(0.7, 5.0, ErrorMessage = "GPA must be between 0.70 and 5.00 (German scale).")]
    [Display(Name = "GPA")]
    public decimal? Gpa { get; set; }

    [Display(Name = "Language level")]
    public string? LanguageLevel { get; set; }

    [StringLength(300)]
    [Display(Name = "CV (link or file name)")]
    public string? Cv { get; set; }

    [Display(Name = "Program")]
    public int? ProgramId { get; set; }

    // ----- GIU academic -----
    [StringLength(50)]
    [Display(Name = "Academic rank")]
    public string? AcademicRank { get; set; }

    [Display(Name = "Department")]
    public int? DeptId { get; set; }

    // ----- Partner professor -----
    [StringLength(50)]
    public string? Title { get; set; }

    [Display(Name = "Partner department")]
    public int? PDeptId { get; set; }

    // ----- Company representative -----
    [StringLength(150)]
    [Display(Name = "Company name")]
    public string? CompanyName { get; set; }

    [StringLength(100)]
    public string? Sector { get; set; }

    [StringLength(100)]
    public string? Position { get; set; }

    [StringLength(100)]
    public string? Location { get; set; }

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        switch (Role)
        {
            case "Student":
                if (string.IsNullOrWhiteSpace(StudentNo))
                    yield return new ValidationResult("Enter the student number.", new[] { nameof(StudentNo) });
                if (CurrentSemester == null)
                    yield return new ValidationResult("Enter the current semester.", new[] { nameof(CurrentSemester) });
                if (ProgramId == null)
                    yield return new ValidationResult("Choose the student's program.", new[] { nameof(ProgramId) });
                break;
            case "GIUAcademic":
                if (string.IsNullOrWhiteSpace(AcademicRank))
                    yield return new ValidationResult("Enter the academic rank.", new[] { nameof(AcademicRank) });
                if (DeptId == null)
                    yield return new ValidationResult("Choose the department.", new[] { nameof(DeptId) });
                break;
            case "PartnerProfessor":
                if (PDeptId == null)
                    yield return new ValidationResult("Choose the partner department.", new[] { nameof(PDeptId) });
                break;
            case "CompanyRepresentative":
                if (string.IsNullOrWhiteSpace(CompanyName))
                    yield return new ValidationResult("Enter the company name.", new[] { nameof(CompanyName) });
                break;
            default:
                yield return new ValidationResult("Choose a valid kind of user.", new[] { nameof(Role) });
                break;
        }
    }
}

/// <summary>Admin sends a notification (Component 5, notifications a).</summary>
public class SendNotificationViewModel
{
    [Required(ErrorMessage = "Choose the person who should receive the notification.")]
    [Display(Name = "Recipient")]
    public int? RecipientId { get; set; }

    [Required(ErrorMessage = "Write the message.")]
    [StringLength(500, ErrorMessage = "The message can have at most 500 characters.")]
    public string Message { get; set; } = "";

    [Required]
    public string Category { get; set; } = "General";

    [Required]
    public string Urgency { get; set; } = "Normal";
}
