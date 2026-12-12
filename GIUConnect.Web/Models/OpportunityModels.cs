using System.ComponentModel.DataAnnotations;

namespace GIUConnect.Web.Models;

/// <summary>CreateShortProgram (Component 3, opportunities a).</summary>
public class ShortProgramViewModel : IValidatableObject
{
    [Required(ErrorMessage = "Enter the title.")]
    [StringLength(200)]
    public string Title { get; set; } = "";

    [StringLength(1000)]
    public string? Description { get; set; }

    [Required(ErrorMessage = "Choose the date applications open.")]
    [DataType(DataType.Date)]
    [Display(Name = "Applications open")]
    public DateTime? AppOpenDate { get; set; }

    [Required(ErrorMessage = "Choose the date applications close.")]
    [DataType(DataType.Date)]
    [Display(Name = "Applications close")]
    public DateTime? AppCloseDate { get; set; }

    [Required(ErrorMessage = "Enter the capacity.")]
    [Range(1, 10000, ErrorMessage = "Capacity must be at least 1.")]
    public int? Capacity { get; set; }

    [Required]
    [Display(Name = "Location mode")]
    public string LocationMode { get; set; } = "Onsite";

    [Display(Name = "Agreement (optional)")]
    public int? AgreementId { get; set; }

    [StringLength(50)]
    public string? Duration { get; set; }

    [StringLength(100)]
    public string? Location { get; set; }

    [StringLength(300)]
    [Display(Name = "Hosting arrangements")]
    public string? HostingArrangements { get; set; }

    [Display(Name = "Host university (empty = GIU)")]
    public int? HostUniId { get; set; }

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        if (AppOpenDate != null && AppCloseDate != null && AppCloseDate < AppOpenDate)
            yield return new ValidationResult("The closing date must be on or after the opening date.", new[] { nameof(AppCloseDate) });
    }
}

/// <summary>AddEligibleProgram (Component 3, opportunities b).</summary>
public class EligibleProgramViewModel
{
    [Required(ErrorMessage = "Choose the opportunity.")]
    [Display(Name = "Opportunity")]
    public int? OppId { get; set; }

    [Required(ErrorMessage = "Choose the program.")]
    [Display(Name = "Program")]
    public int? ProgramId { get; set; }
}

/// <summary>SubmitThesisTopic (Component 3, opportunities c). The provider is the logged-in user.</summary>
public class ThesisTopicViewModel : IValidatableObject
{
    [Required(ErrorMessage = "Enter the topic title.")]
    [StringLength(200)]
    public string Title { get; set; } = "";

    [StringLength(1000)]
    public string? Description { get; set; }

    [Required(ErrorMessage = "Choose the date applications open.")]
    [DataType(DataType.Date)]
    [Display(Name = "Applications open")]
    public DateTime? AppOpenDate { get; set; }

    [Required(ErrorMessage = "Choose the date applications close.")]
    [DataType(DataType.Date)]
    [Display(Name = "Applications close")]
    public DateTime? AppCloseDate { get; set; }

    [Required(ErrorMessage = "Enter how many students can take the topic.")]
    [Range(1, 50, ErrorMessage = "Capacity must be between 1 and 50.")]
    public int? Capacity { get; set; }

    [Required]
    [Display(Name = "Location mode")]
    public string LocationMode { get; set; } = "Onsite";

    [Display(Name = "Agreement (optional)")]
    public int? AgreementId { get; set; }

    [StringLength(500)]
    [Display(Name = "Expected outcomes")]
    public string? ExpectedOutcomes { get; set; }

    [StringLength(300)]
    [Display(Name = "Funding information")]
    public string? FundingInfo { get; set; }

    [StringLength(300)]
    [Display(Name = "Travel information")]
    public string? TravelInfo { get; set; }

    [StringLength(300)]
    [Display(Name = "Accommodation information")]
    public string? AccommodationInfo { get; set; }

    [Required(ErrorMessage = "Choose the GIU supervisor.")]
    [Display(Name = "GIU supervisor")]
    public int? SupervisorId { get; set; }

    [Display(Name = "Partner co-supervisor (optional)")]
    public int? CoSupervisorId { get; set; }

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        if (AppOpenDate != null && AppCloseDate != null && AppCloseDate < AppOpenDate)
            yield return new ValidationResult("The closing date must be on or after the opening date.", new[] { nameof(AppCloseDate) });
    }
}

/// <summary>ScheduleInterview (Component 4, selection b).</summary>
public class ScheduleInterviewViewModel
{
    [Required] public int? AppId { get; set; }
    [Required] public int? OppId { get; set; }

    [Required(ErrorMessage = "Choose the interview date.")]
    [DataType(DataType.Date)]
    public DateTime? Date { get; set; }

    [Required(ErrorMessage = "Choose the interview time.")]
    [DataType(DataType.Time)]
    public TimeSpan? Time { get; set; }

    [Required]
    [Display(Name = "Mode")]
    public string LocationMode { get; set; } = "Online";
}

/// <summary>CreateParticipation (Component 4, participations a).</summary>
public class ParticipationViewModel : IValidatableObject
{
    [Required] public int? AppId { get; set; }
    [Required] public int? OppId { get; set; }

    [Required(ErrorMessage = "Choose the start date.")]
    [DataType(DataType.Date)]
    [Display(Name = "Start date")]
    public DateTime? StartDate { get; set; }

    [Required(ErrorMessage = "Choose the end date.")]
    [DataType(DataType.Date)]
    [Display(Name = "End date")]
    public DateTime? EndDate { get; set; }

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        if (StartDate != null && EndDate != null && EndDate < StartDate)
            yield return new ValidationResult("The end date must be on or after the start date.", new[] { nameof(EndDate) });
    }
}

/// <summary>CreateResearchProject (Component 5, research a). The PI is the logged-in academic.</summary>
public class ResearchProjectViewModel : IValidatableObject
{
    [Required(ErrorMessage = "Enter the project title.")]
    [StringLength(200)]
    public string Title { get; set; } = "";

    [StringLength(1000)]
    public string? Description { get; set; }

    [Required(ErrorMessage = "Choose the start date.")]
    [DataType(DataType.Date)]
    [Display(Name = "Start date")]
    public DateTime? StartDate { get; set; }

    [Required(ErrorMessage = "Choose the end date.")]
    [DataType(DataType.Date)]
    [Display(Name = "End date")]
    public DateTime? EndDate { get; set; }

    [Display(Name = "Research agreement (optional)")]
    public int? ResAgreementId { get; set; }

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        if (StartDate != null && EndDate != null && EndDate <= StartDate)
            yield return new ValidationResult("The end date must be after the start date.", new[] { nameof(EndDate) });
    }
}

/// <summary>JoinResearchProject (Component 5, research b). The professor is the logged-in user.</summary>
public class JoinProjectViewModel
{
    [Required(ErrorMessage = "Choose the project.")]
    [Display(Name = "Research project")]
    public int? ProjectId { get; set; }

    [Required(ErrorMessage = "Enter your role in the project.")]
    [StringLength(50)]
    public string Role { get; set; } = "Co-Investigator";
}
