import { expect, test } from "@astur-mobile/test";

test.beforeEach(async ({ device }) => {
  await device.app.launch();
  await device.getByText("En Avant").tap();
});

test("每日背诵卡片可翻转到例句面并翻回", async ({ device }) => {
  await expect(device.getByLabel("当前卡面：词汇 · 记忆")).toBeVisible();
  await device.getByLabel("看例句").tap();
  await expect(device.getByLabel("当前卡面：例句 · 用法")).toBeVisible();
  await device.getByLabel("收起例句").tap();
  await expect(device.getByLabel("当前卡面：词汇 · 记忆")).toBeVisible();
});

test("卡片评分按钮推进到下一张", async ({ device }) => {
  await expect(device.getByText("记住了 ✓")).toBeVisible();
  await device.getByText("忘记了 ↻").tap();
  await expect(device.getByText("记住了 ✓")).toBeVisible();
});
