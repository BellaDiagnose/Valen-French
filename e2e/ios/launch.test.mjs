import { expect, test } from "@astur-mobile/test";

test("启动后显示首页与内容库", async ({ device }) => {
  await device.app.launch();
  await expect(device.getByText("今天按计划学")).toBeVisible();
  await expect(device.getByText("内容库 · 自由学习")).toBeVisible();
  await expect(device.getByText("En Avant")).toBeVisible();
});
