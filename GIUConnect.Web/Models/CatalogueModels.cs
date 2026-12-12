using System.ComponentModel.DataAnnotations;

namespace GIUConnect.Web.Models;

/// <summary>AddProgram (Component 1, catalogue a).</summary>
public class AddProgramViewModel
{
    [Required(ErrorMessage = "Enter the program name.")]
    [StringLength(150)]
    public string Name { get; set; } = "";

    [Required(ErrorMessage = "Choose the degree level.")]
    [Display(Name = "Degree level")]
    public string DegreeLevel { get; set; } = "Bachelor";

    [Required(ErrorMessage = "Enter the total credit hours.")]
    [Range(1, 400, ErrorMessage = "Total credit hours must be between 1 and 400.")]
    [Display(Name = "Total credit hours")]
    public int? TotalCreditHours { get; set; }

    [StringLength(500)]
    public string? Description { get; set; }

    [Required(ErrorMessage = "Choose the department.")]
    [Display(Name = "Department")]
    public int? DeptId { get; set; }
}

/// <summary>AddCourse (Component 1, catalogue b).</summary>
public class AddCourseViewModel
{
    [Required(ErrorMessage = "Enter the course code.")]
    [StringLength(20)]
    public string Code { get; set; } = "";

    [Required(ErrorMessage = "Enter the course title.")]
    [StringLength(150)]
    public string Title { get; set; } = "";

    [Required(ErrorMessage = "Enter the credit hours.")]
    [Range(1, 30, ErrorMessage = "Credit hours must be between 1 and 30.")]
    [Display(Name = "Credit hours")]
    public int? CreditHours { get; set; }

    [Required(ErrorMessage = "Enter the level (semester).")]
    [Range(1, 10, ErrorMessage = "The level must be between 1 and 10.")]
    public int? Level { get; set; }

    [Required(ErrorMessage = "Choose the program.")]
    [Display(Name = "Program")]
    public int? ProgramId { get; set; }
}

/// <summary>AddPartnerUniversity (Component 1, catalogue c).</summary>
public class AddPartnerUniversityViewModel
{
    [Required(ErrorMessage = "Enter the university name.")]
    [StringLength(150)]
    public string Name { get; set; } = "";

    [Required(ErrorMessage = "Enter the country.")]
    [StringLength(60)]
    public string Country { get; set; } = "";

    [StringLength(60)]
    public string? City { get; set; }

    [StringLength(500)]
    public string? Description { get; set; }

    [Required]
    [Display(Name = "Partnership status")]
    public string PartnershipStatus { get; set; } = "Prospective";

    [StringLength(300)]
    [Display(Name = "Contact information")]
    public string? ContactInfo { get; set; }
}

/// <summary>UpdateStudentProfile (Component 1, student profiles b).</summary>
public class UpdateStudentProfileViewModel
{
    [Required(ErrorMessage = "Enter your current semester.")]
    [Range(1, 14, ErrorMessage = "The semester must be between 1 and 14.")]
    [Display(Name = "Current semester")]
    public int? CurrentSemester { get; set; }

    [Display(Name = "Language level")]
    public string? LanguageLevel { get; set; }

    [StringLength(300)]
    [Display(Name = "CV (link or file name)")]
    public string? Cv { get; set; }
}
