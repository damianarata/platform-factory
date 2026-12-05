import { describe, expect, it } from "vitest";
import { greeting } from "./greeting";

describe("greeting", () => {
  it("includes the app name", () => {
    expect(greeting("portal")).toBe("Hello from portal");
  });
});
