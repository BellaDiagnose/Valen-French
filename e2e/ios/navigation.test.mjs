import { expect, test } from "@astur-mobile/test";

test("顶部按钮在首页进入设置并可返回", async ({ device }) => {
  await device.app.launch();
  await device.getByLabel("设置").tap();
  await expect(device.getByText("学习档案")).toBeVisible();
  await device.getByLabel("返回首页").tap();
  await expect(device.getByText("今天按计划学")).toBeVisible();
});

test("模块卡片进入学习页并切换标签", async ({ device }) => {
  await device.app.launch();
  await device.getByText("En Avant").tap();
  await expect(device.getByLabel("每日背诵")).toBeVisible();
  await device.getByLabel("自测").tap();
  await expect(device.getByLabel("答题设置", { exact: false })).toBeVisible();
  await device.getByLabel("每日背诵").tap();
  await expect(device.getByLabel("每日背诵")).toBeSelected();
});
