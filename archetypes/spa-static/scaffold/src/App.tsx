import { greeting } from "./greeting";

export function App() {
  return <h1>{greeting(import.meta.env.VITE_APP_NAME ?? "web")}</h1>;
}
