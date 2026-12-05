using Amazon.Lambda.Core;

[assembly: LambdaSerializer(typeof(Amazon.Lambda.Serialization.SystemTextJson.DefaultLambdaJsonSerializer))]

namespace Function;

public record Request(string Name);

public record Response(int StatusCode, string Message);

public class Handler
{
    public Response FunctionHandler(Request request, ILambdaContext context)
    {
        return new Response(200, $"Hello, {request.Name}");
    }
}
