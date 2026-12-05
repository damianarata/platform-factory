FROM mcr.microsoft.com/dotnet/aspnet:8.0-noble-chiseled

WORKDIR /app
COPY out/ .

ENV ASPNETCORE_HTTP_PORTS=8080
EXPOSE 8080
ENTRYPOINT ["dotnet", "App.dll"]
