import { buildApp } from "./app.js";

const app = buildApp();
const port = Number(process.env.PORT ?? 8080);

app.listen({ host: "0.0.0.0", port }).catch((error) => {
  app.log.error(error);
  process.exit(1);
});
