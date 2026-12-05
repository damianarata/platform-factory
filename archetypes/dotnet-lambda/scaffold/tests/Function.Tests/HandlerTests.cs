using Amazon.Lambda.TestUtilities;
using Function;
using Xunit;

namespace Function.Tests;

public class HandlerTests
{
    [Fact]
    public void ReturnsGreeting()
    {
        var response = new Handler().FunctionHandler(new Request("world"), new TestLambdaContext());
        Assert.Equal(200, response.StatusCode);
        Assert.Equal("Hello, world", response.Message);
    }
}
