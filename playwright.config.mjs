import { defineConfig } from "@astur-mobile/test";

const simulatorName = process.env.ASTUR_SIMULATOR || "iPhone 16 Pro";
const appPath = process.env.ASTUR_APP_PATH || "./ios/build/Debug-iphonesimulator/ValenFrench.app";

export default defineConfig({
  testDir: "./e2e/ios",
  timeout: 120_000,
  expect: { timeout: 15_000 },
  workers: 1,
  fullyParallel: false,
  retries: 0,
  outputDir: "test-results/ios",
  reporter: [
    ["list"],
    ["junit", { outputFile: "test-results/ios/results.xml" }],
    ["html", { outputFolder: "playwright-report/ios", open: "never" }]
  ],
  use: {
    astur: {
      platform: "ios",
      timeout: 15_000,
      device: { kind: "simulator", name: simulatorName },
      app: { path: appPath, bundleId: "cn.valenrobotic.bellafrench", install: "always" },
      artifacts: { screenshot: "only-on-failure", video: "retain-on-failure" },
      keyboard: { dismiss: "auto" }
    }
  }
});
