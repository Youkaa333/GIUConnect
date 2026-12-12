using System.ComponentModel.DataAnnotations;

namespace GIUConnect.Web.Models;

/// <summary>CreateMobilityAgreement (Component 2, agreements a). The coordinator is the logged-in user.</summary>
public class CreateMobilityAgreementViewModel : IValidatableObject
{
    [Required(ErrorMessage = "Enter the agreement title.")]
    [StringLength(200)]
    public string Title { get; set; } = "";

    [StringLength(500)]
    public string? Scope { get; set; }

    [Required(ErrorMessage = "Choose the start date.")]
    [DataType(DataType.Date)]
    [Display(Name = "Start date")]
    public DateTime? StartDate { get; set; }

    [Required(ErrorMessage = "Choose the end date.")]
    [DataType(DataType.Date)]
    [Display(Name = "End date")]
    public DateTime? EndDate { get; set; }

    [Required(ErrorMessage = "Choose the partner university.")]
    [Display(Name = "Partner university")]
    public int? PartnerUniId { get; set; }

    [StringLength(500)]
    [Display(Name = "Exchange terms")]
    public string? ExchangeTerms { get; set; }

    [StringLength(500)]
    [Display(Name = "Double degree terms")]
    public string? DoubleDegreeTerms { get; set; }

    [Required(ErrorMessage = "Enter the seat quota.")]
    [Range(1, 1000, ErrorMessage = "The seat quota must be between 1 and 1000.")]
    [Display(Name = "Seat quota")]
    public int? SeatQuota { get; set; }

    [StringLength(300)]
    [Display(Name = "Tuition arrangement")]
    public string? TuitionArrangement { get; set; }

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        if (StartDate != null && EndDate != null && EndDate <= StartDate)
            yield return new ValidationResult("The end date must be after the start date.", new[] { nameof(EndDate) });
    }
}

/// <summary>UpdateAgreementStatus (Component 2, agreements b).</summary>
public class UpdateAgreementStatusViewModel
{
    [Required(ErrorMessage = "Choose the agreement.")]
    [Display(Name = "Agreement")]
    public int? AgreementId { get; set; }

    [Required(ErrorMessage = "Choose the new status.")]
    [Display(Name = "New status")]
    public string Status { get; set; } = "";
}

/// <summary>ScheduleProfessorVisit (Component 2, visits a). The coordinator is the logged-in user.</summary>
public class ScheduleVisitViewModel : IValidatableObject
{
    [Required(ErrorMessage = "Choose the partner professor.")]
    [Display(Name = "Partner professor")]
    public int? PartnerProfId { get; set; }

    [Required(ErrorMessage = "Choose the host faculty.")]
    [Display(Name = "Host faculty")]
    public int? HostFacultyId { get; set; }

    [Required(ErrorMessage = "Choose the agreement.")]
    [Display(Name = "Agreement")]
    public int? AgreementId { get; set; }

    [Required(ErrorMessage = "Choose the start date.")]
    [DataType(DataType.Date)]
    [Display(Name = "Start date")]
    public DateTime? StartDate { get; set; }

    [Required(ErrorMessage = "Choose the end date.")]
    [DataType(DataType.Date)]
    [Display(Name = "End date")]
    public DateTime? EndDate { get; set; }

    [StringLength(300)]
    public string? Purpose { get; set; }

    [StringLength(300)]
    [Display(Name = "Travel arrangements")]
    public string? TravelArr { get; set; }

    [StringLength(300)]
    [Display(Name = "Accommodation arrangements")]
    public string? AccommodationArr { get; set; }

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        if (StartDate != null && EndDate != null && EndDate < StartDate)
            yield return new ValidationResult("The end date must be on or after the start date.", new[] { nameof(EndDate) });
    }
}

/// <summary>AddAgendaItem (Component 2, visits b).</summary>
public class AgendaItemViewModel
{
    [Required(ErrorMessage = "Choose the visit.")]
    [Display(Name = "Visit")]
    public int? VisitId { get; set; }

    [Required(ErrorMessage = "Choose the activity type.")]
    [Display(Name = "Activity type")]
    public string ActivityType { get; set; } = "Lecture";

    [Required(ErrorMessage = "Enter the activity title.")]
    [StringLength(200)]
    public string Title { get; set; } = "";

    [Required(ErrorMessage = "Choose the date and time.")]
    [DataType(DataType.DateTime)]
    [Display(Name = "Date and time")]
    public DateTime? When { get; set; }

    [StringLength(100)]
    public string? Location { get; set; }

    [StringLength(100)]
    public string? Audience { get; set; }
}

/// <summary>RequestVisit (Component 2, visits c). The professor is the logged-in user.</summary>
public class RequestVisitViewModel : IValidatableObject
{
    [Required(ErrorMessage = "Choose the agreement.")]
    [Display(Name = "Agreement")]
    public int? AgreementId { get; set; }

    [Required(ErrorMessage = "Choose the GIU faculty you want to visit.")]
    [Display(Name = "Host faculty")]
    public int? HostFacultyId { get; set; }

    [Required(ErrorMessage = "Choose the start date.")]
    [DataType(DataType.Date)]
    [Display(Name = "Start date")]
    public DateTime? StartDate { get; set; }

    [Required(ErrorMessage = "Choose the end date.")]
    [DataType(DataType.Date)]
    [Display(Name = "End date")]
    public DateTime? EndDate { get; set; }

    [StringLength(300)]
    public string? Purpose { get; set; }

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        if (StartDate != null && EndDate != null && EndDate < StartDate)
            yield return new ValidationResult("The end date must be on or after the start date.", new[] { nameof(EndDate) });
    }
}
