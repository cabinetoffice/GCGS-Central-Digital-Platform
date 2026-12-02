using System.Net;
using CO.CDP.Authentication.Services;
using FluentAssertions;
using Moq;
using Moq.Protected;

namespace CO.CDP.Authentication.Tests;

/// <summary>
/// The /revocation call against the Organisation Authority's actual contract. The Authority
/// switches on token_type_hint and rejects anything else, so a request without the hint is a
/// 400 — which EnsureSuccessStatusCode then throws out of what is normally a logout.
/// </summary>
public class TokenExchangeServiceTests
{
    private const string RefreshToken = "placeholder-refresh-token";

    private readonly List<Dictionary<string, string>> _posted = new();
    private readonly List<string> _paths = new();

    /// <summary>
    /// Stands in for the Authority's /revocation endpoint as Endpoint.cs implements it: 200 for
    /// token_type_hint=refresh_token, 400 "Unsupported token type" for every other value and
    /// for an absent hint.
    /// </summary>
    private ITokenExchangeService BuildService()
    {
        var handler = new Mock<HttpMessageHandler>(MockBehavior.Strict);
        handler.Protected()
            .Setup<Task<HttpResponseMessage>>("SendAsync", ItExpr.IsAny<HttpRequestMessage>(), ItExpr.IsAny<CancellationToken>())
            .Returns(async (HttpRequestMessage request, CancellationToken ct) =>
            {
                _paths.Add(request.RequestUri!.AbsolutePath);
                var body = await request.Content!.ReadAsStringAsync(ct);
                var form = body.Split('&', StringSplitOptions.RemoveEmptyEntries)
                    .Select(pair => pair.Split('=', 2))
                    .ToDictionary(parts => Uri.UnescapeDataString(parts[0]),
                        parts => parts.Length > 1 ? Uri.UnescapeDataString(parts[1].Replace('+', ' ')) : string.Empty);
                _posted.Add(form);

                return form.TryGetValue("token_type_hint", out var hint) && hint == "refresh_token"
                    ? new HttpResponseMessage(HttpStatusCode.OK)
                    : new HttpResponseMessage(HttpStatusCode.BadRequest)
                    {
                        Content = new StringContent("""{"detail":"Unsupported token type"}""")
                    };
            });

        var factory = new Mock<IHttpClientFactory>();
        factory.Setup(f => f.CreateClient(TokenExchangeService.HttpClientName))
            .Returns(new HttpClient(handler.Object) { BaseAddress = new Uri("https://authority.test.local") });

        return new TokenExchangeService(factory.Object, TimeProvider.System);
    }

    [Fact]
    public async Task Revoking_a_refresh_token_sends_the_token_type_hint_the_Authority_requires()
    {
        var service = BuildService();

        await service.RevokeRefreshTokenAsync(RefreshToken);

        _paths.Should().ContainSingle().Which.Should().Be("/revocation");
        var form = _posted.Should().ContainSingle().Subject;
        form.Should().ContainKey("token_type_hint").WhoseValue.Should().Be("refresh_token",
            "the Authority's /revocation switches on this and 400s without it");
        form.Should().ContainKey("token").WhoseValue.Should().Be(RefreshToken);
    }

    [Fact]
    public async Task Revoking_a_refresh_token_does_not_throw()
    {
        var service = BuildService();

        var revoke = async () => await service.RevokeRefreshTokenAsync(RefreshToken);

        await revoke.Should().NotThrowAsync(
            "a failed revocation surfaces as an exception out of sign-out, because the call uses EnsureSuccessStatusCode");
    }
}
