using System.Data;
using System.Globalization;

namespace GIUConnect.Web.Helpers;

/// <summary>Small formatting helpers used by the views.</summary>
public static class Ui
{
    /// <summary>"fill_percentage" -> "Fill percentage", "ShortProgram" -> "Short program"</summary>
    public static string Humanize(string columnName)
    {
        // put a space before a capital that follows a lower-case letter, then replace underscores
        var text = System.Text.RegularExpressions.Regex.Replace(columnName, "([a-z])([A-Z])", "$1 $2");
        text = text.Replace('_', ' ').Trim();
        if (text.Length == 0) return text;
        return char.ToUpper(text[0]) + (text.Contains(' ') ? text[1..].ToLower() : text[1..]);
    }

    /// <summary>Formats a database value for display (dates, times, booleans, NULL).</summary>
    public static string Format(object? value)
    {
        return value switch
        {
            null or DBNull => "—",
            DateTime d when d.TimeOfDay == TimeSpan.Zero => d.ToString("yyyy-MM-dd"),
            DateTime d => d.ToString("yyyy-MM-dd HH:mm"),
            TimeSpan t => t.ToString(@"hh\:mm"),
            bool b => b ? "Yes" : "No",
            decimal m => m.ToString("0.##", CultureInfo.InvariantCulture),
            _ => value.ToString() ?? ""
        };
    }

    /// <summary>Bootstrap colour of a status badge.</summary>
    public static string BadgeClass(string? status) => status switch
    {
        "Active" or "Open" or "Accepted" or "Approved" or "Passed" or "Completed" or "Published" or "Confirmed" => "text-bg-success",
        "Pending" or "Requested" or "Planned" or "In Progress" or "Submitted" or "On Hold" or "Draft" or "Prospective" or "Upcoming" => "text-bg-warning",
        "Rejected" or "Failed" or "Cancelled" or "Terminated" or "Suspended" or "Deactivated" or "No Show" or "Expired" or "Ended" => "text-bg-danger",
        "Closed" or "Withdrawn" or "Past" => "text-bg-secondary",
        "Scheduled" => "text-bg-info",
        _ => "text-bg-light border"
    };

    /// <summary>Columns whose values are shown as coloured badges in generic tables.</summary>
    public static bool IsStatusColumn(string column) =>
        column is "status" or "account_status" or "application_status" or "approval_status"
            or "outcome" or "timing" or "partnership_status";

    /// <summary>Value of a column in a row, or null when the column does not exist.</summary>
    public static object? Get(DataRow row, string column) =>
        row.Table.Columns.Contains(column) && row[column] != DBNull.Value ? row[column] : null;
}
