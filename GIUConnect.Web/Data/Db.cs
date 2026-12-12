using System.Data;
using Microsoft.Data.SqlClient;

namespace GIUConnect.Web.Data;

/// <summary>Result of a stored procedure call.</summary>
public class ProcResult
{
    /// <summary>Confirmation text: the "Message" column the procedure SELECTs, or its PRINT output.</summary>
    public string Message { get; set; } = "Done.";

    /// <summary>The "NewId" column (new person_id, opp_id, ...) when the procedure returns one.</summary>
    public int? NewId { get; set; }

    /// <summary>The last result set (used by UserLogin, which returns the user's row).</summary>
    public DataTable Table { get; set; } = new DataTable();

    /// <summary>Messages sent with PRINT / RAISERROR with a low severity.</summary>
    public List<string> InfoMessages { get; } = new();
}

/// <summary>
/// The only class that talks to SQL Server (plain ADO.NET, no Entity Framework).
///  - ExecProc : runs a Milestone 2 stored procedure (CommandType.StoredProcedure)
///  - Query    : runs SELECT * FROM dbo.SomeFunction(@p) and returns a DataTable
///  - Scalar   : runs SELECT dbo.SomeScalarFunction(@p) and returns one value
/// Every call opens its own connection and closes it at the end of the "using" block.
/// </summary>
public class Db
{
    private readonly string _connectionString;

    public Db(IConfiguration configuration)
    {
        _connectionString = configuration.GetConnectionString("GIUConnect")
            ?? throw new InvalidOperationException("Connection string 'GIUConnect' is missing in appsettings.json.");
    }

    /// <summary>Short helper to build a parameter; null becomes SQL NULL.</summary>
    public static SqlParameter P(string name, object? value) => new SqlParameter(name, value ?? DBNull.Value);

    /// <summary>Runs a stored procedure and reads its confirmation message.</summary>
    public ProcResult ExecProc(string procedureName, params SqlParameter[] parameters)
    {
        var result = new ProcResult();

        using var connection = new SqlConnection(_connectionString);
        // some procedures may return their confirmation with PRINT: capture those messages too
        connection.InfoMessage += (sender, e) => result.InfoMessages.Add(e.Message);

        using var command = new SqlCommand(procedureName, connection);
        command.CommandType = CommandType.StoredProcedure;
        command.Parameters.AddRange(parameters);

        connection.Open();
        using var reader = command.ExecuteReader();

        // A procedure can return several result sets (for example DecideApplication also runs
        // NotifyApplicationStatus). DataTable.Load reads one result set and moves to the next.
        var tables = new List<DataTable>();
        while (!reader.IsClosed)
        {
            var table = new DataTable();
            table.Load(reader);
            tables.Add(table);
        }

        if (tables.Count > 0)
            result.Table = tables[^1];

        // the confirmation is the LAST result set that has a "Message" column
        var confirmation = tables.LastOrDefault(t => t.Columns.Contains("Message") && t.Rows.Count > 0);
        if (confirmation != null)
        {
            result.Message = confirmation.Rows[0]["Message"]?.ToString() ?? "Done.";
            if (confirmation.Columns.Contains("NewId") && confirmation.Rows[0]["NewId"] != DBNull.Value)
                result.NewId = Convert.ToInt32(confirmation.Rows[0]["NewId"]);
        }
        else if (result.InfoMessages.Count > 0)
        {
            result.Message = string.Join(" ", result.InfoMessages);
        }

        return result;
    }

    /// <summary>Runs a SELECT (normally on a table-valued function) and returns the rows.</summary>
    public DataTable Query(string sql, params SqlParameter[] parameters)
    {
        using var connection = new SqlConnection(_connectionString);
        using var command = new SqlCommand(sql, connection);
        command.Parameters.AddRange(parameters);

        connection.Open();
        using var reader = command.ExecuteReader();
        var table = new DataTable();
        table.Load(reader);
        return table;
    }

    /// <summary>Runs a SELECT that returns one value (normally a scalar function).</summary>
    public object? Scalar(string sql, params SqlParameter[] parameters)
    {
        using var connection = new SqlConnection(_connectionString);
        using var command = new SqlCommand(sql, connection);
        command.Parameters.AddRange(parameters);

        connection.Open();
        var value = command.ExecuteScalar();
        return value == DBNull.Value ? null : value;
    }

    /// <summary>
    /// Turns a SqlException into a message for the user.
    /// Errors 50000+ come from our own THROW statements and already explain the problem and the fix.
    /// </summary>
    public static string FriendlyError(SqlException ex)
    {
        if (ex.Number >= 50000)
            return ex.Message;

        return ex.Number switch
        {
            2627 or 2601 => "This record already exists. Check the values you entered and try again.",
            547 => "The values break a database rule (for example a value outside the allowed range, " +
                   "or an item that does not exist). Check the form and try again.",
            245 or 8114 or 241 or 242 => "One of the values has the wrong format. Check the numbers and dates and try again.",
            -2 => "The database took too long to answer. Please try again.",
            2 or 53 or -1 or 4060 or 18456 =>
                "Cannot connect to the database. Make sure SQL Server is running, the GIUConnect database exists, " +
                "and the connection string in appsettings.json is correct.",
            _ => "The database could not complete the action: " + ex.Message
        };
    }
}
