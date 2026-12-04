import { expect, test, type Page } from "@playwright/test";
import { groqRequests, resetMocks, seed, signIn } from "./support/session";

const USER_ID = "00000000-0000-4000-8000-000000000001";

// Related bits from earlier topic chats are pulled into a new chat automatically,
// so Selrano can know the owner across separate conversations.

const composer = '[aria-label="Chat message"]';
const bubbles = 'article[aria-label="Selrano response"]';

async function ask(page: Page, text: string) {
  const before = await page.locator(bubbles).count();
  await page.locator(composer).fill(text);
  await page.locator(composer).press("Enter");
  await expect(page.locator(bubbles)).toHaveCount(before + 1, { timeout: 25_000 });
  await expect(page.locator('section[aria-busy="false"]')).toBeVisible({ timeout: 25_000 });
}

async function lastAnswerPrompt() {
  const answers = (await groqRequests()).filter((r) => r.stream);
  return String(answers[answers.length - 1]?.systemText || "");
}

test.describe("past chats", () => {
  test.skip(Boolean(process.env.E2E_BASE_URL), "needs the local fake services");

  test.beforeEach(async ({ context }) => {
    await resetMocks();
    await signIn(context);
  });

  test("a new chat quietly pulls related excerpts from earlier topic chats", async ({ page }) => {
    const earlierThread = "22222222-2222-4222-8222-222222222222";
    await seed("chat_threads", [
      { id: earlierThread, user_id: USER_ID, project_id: null, title: "Apartment hunt", temporary: false }
    ]);
    await seed("chat_messages", [
      {
        thread_id: earlierThread,
        user_id: USER_ID,
        role: "user",
        content: "I decided to take the apartment on Maple Street with the lower rent."
      },
      {
        thread_id: earlierThread,
        user_id: USER_ID,
        role: "assistant",
        content: "Got it. Maple Street apartment, lower rent."
      }
    ]);

    await page.goto("/chats");
    await ask(page, "Remind me which apartment I chose and why");
    const prompt = await lastAnswerPrompt();
    expect(prompt).toContain("Maple Street");
    expect(prompt).toMatch(/\[C1\]/);
    expect(prompt).toContain("Related excerpts from the user's earlier topic chats");
  });

  test("unrelated questions do not drag in leftover topic chats", async ({ page }) => {
    const earlierThread = "33333333-3333-4333-8333-333333333333";
    await seed("chat_threads", [
      { id: earlierThread, user_id: USER_ID, project_id: null, title: "Apartment hunt", temporary: false }
    ]);
    await seed("chat_messages", [
      {
        thread_id: earlierThread,
        user_id: USER_ID,
        role: "user",
        content: "I decided to take the apartment on Maple Street with the lower rent."
      }
    ]);

    await page.goto("/chats");
    await ask(page, "Explain how tides work in the ocean");
    const prompt = await lastAnswerPrompt();
    expect(prompt).not.toContain("Maple Street");
  });
});
