using CO.CDP.Authentication.Models;
using System.Net.Http.Json;

namespace CO.CDP.Authentication.Services;

internal sealed class TokenExchangeService : ITokenExchangeService
{
    public const string HttpClientName = "AuthorityApi";
    private readonly IHttpClientFactory _httpClientFactory;
    private readonly TimeProvider _timeProvider;

    public TokenExchangeService(IHttpClientFactory httpClientFactory, TimeProvider timeProvider)
    {
        _httpClientFactory = httpClientFactory;
        _timeProvider = timeProvider;
    }

    public async Task<AuthorityTokenSet> ExchangeOneLoginTokenAsync(string oneLoginToken, CancellationToken cancellationToken = default)
    {
        var httpClient = _httpClientFactory.CreateClient(HttpClientName);

        var requestBody = new Dictionary<string, string>
        {
            { "grant_type", "client_credentials" },
            { "client_secret", oneLoginToken }
        };

        var response = await httpClient.PostAsync(
            "/token",
            new FormUrlEncodedContent(requestBody),
            cancellationToken);

        response.EnsureSuccessStatusCode();

        var tokenResponse = await response.Content.ReadFromJsonAsync<TokenResponse>(cancellationToken)
            ?? throw new InvalidOperationException("Failed to deserialize token response");

        return AuthorityTokenSet.Create(
            tokenResponse.AccessToken,
            tokenResponse.RefreshToken,
            tokenResponse.ExpiresIn,
            tokenResponse.RefreshExpiresIn,
            _timeProvider.GetUtcNow());
    }

    public async Task<AuthorityTokenSet> RefreshTokensAsync(string refreshToken, CancellationToken cancellationToken = default)
    {
        var httpClient = _httpClientFactory.CreateClient(HttpClientName);

        var requestBody = new Dictionary<string, string>
        {
            { "grant_type", "refresh_token" },
            { "refresh_token", refreshToken }
        };

        var response = await httpClient.PostAsync(
            "/token",
            new FormUrlEncodedContent(requestBody),
            cancellationToken);

        response.EnsureSuccessStatusCode();

        var tokenResponse = await response.Content.ReadFromJsonAsync<TokenResponse>(cancellationToken)
            ?? throw new InvalidOperationException("Failed to deserialize token response");

        return AuthorityTokenSet.Create(
            tokenResponse.AccessToken,
            tokenResponse.RefreshToken,
            tokenResponse.ExpiresIn,
            tokenResponse.RefreshExpiresIn,
            _timeProvider.GetUtcNow());
    }

    /// <summary>
    /// Revokes the refresh token at the Authority's /revocation endpoint.
    /// </summary>
    /// <remarks>
    /// token_type_hint is REQUIRED here, not an optimisation. The Authority switches on it and
    /// answers 400 "Unsupported token type" for anything other than refresh_token — an absent
    /// hint included — so this call failed on every use before the hint was sent, and
    /// EnsureSuccessStatusCode turned that into an exception out of what is normally a logout.
    /// </remarks>
    public async Task RevokeRefreshTokenAsync(string refreshToken, CancellationToken cancellationToken = default)
    {
        var httpClient = _httpClientFactory.CreateClient(HttpClientName);

        var requestBody = new Dictionary<string, string>
        {
            { "token", refreshToken },
            { "token_type_hint", "refresh_token" }
        };

        var response = await httpClient.PostAsync(
            "/revocation",
            new FormUrlEncodedContent(requestBody),
            cancellationToken);

        response.EnsureSuccessStatusCode();
    }
}

