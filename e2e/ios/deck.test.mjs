import { expect, test } from "@astur-mobile/test";

test("空卡组时显示完成态与复习计划入口", async ({ device }) => {
  await device.app.launch();
  await device.getByText("En Avant").tap();

  const hasCard = await device.getByLabel("当前卡面：词汇 · 记忆").count();
  if (hasCard === 0) {
    await expect(device.getByText("今天的卡组已完成")).toBeVisible();
    await device.getByText("查看复习计划").tap();
    await expect(device.getByLabel("复习计划")).toBeSelected();
  }
});
