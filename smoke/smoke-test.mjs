import { chromium } from "playwright";

const APP_URL = process.env.APP_URL;
if (!APP_URL) {
  console.error("Set APP_URL, for example APP_URL=https://app.giveahand.uk");
  process.exit(2);
}

const failures = [];
const browser = await chromium.launch();
const page = await browser.newPage();

// Record any Supabase API request that never gets a reply, such as a wrong URL
page.on("requestfailed", (request) => {
  if (request.url().includes("/rest/v1/")) {
    failures.push(`Supabase request failed: ${request.url()} (${request.failure()?.errorText})`);
  }
});

async function check(name, steps) {
  try {
    await steps();
    console.log(`PASS  ${name}`);
  } catch (error) {
    console.log(`FAIL  ${name}`);
    failures.push(`${name}: ${error.message.split("\n")[0]}`);
  }
}

await check("Home page loads", async () => {
  const response = await page.goto(`${APP_URL}/`, { waitUntil: "domcontentloaded" });
  if (response.status() !== 200) throw new Error(`returned ${response.status()}`);
  await page.getByRole("heading", { level: 1 }).first().waitFor({ timeout: 15000 });
});

await check("Pages load on a direct visit", async () => {
  for (const path of ["/tasks", "/how-it-works", "/faq", "/login", "/signup"]) {
    const response = await page.goto(`${APP_URL}${path}`, { waitUntil: "domcontentloaded" });
    if (response.status() !== 200) throw new Error(`${path} returned ${response.status()}`);
  }
});

await check("Tasks load from Supabase", async () => {
  const tasksQuery = page
    .waitForResponse((r) => r.url().includes("/rest/v1/tasks"), { timeout: 20000 })
    .catch(() => null);

  await page.goto(`${APP_URL}/tasks`, { waitUntil: "domcontentloaded" });

  const reply = await tasksQuery;
  if (!reply) throw new Error("no reply from Supabase for the tasks query");
  if (!reply.ok()) throw new Error(`Supabase tasks query returned ${reply.status()}`);

  await page.getByRole("heading", { name: "Available Tasks" }).waitFor({ timeout: 15000 });
  if (await page.getByText("Failed to load tasks").isVisible()) {
    throw new Error('page shows "Failed to load tasks"');
  }
});

if (failures.length) {
  await page.screenshot({ path: "smoke-failure.png", fullPage: true });
}
await browser.close();

if (failures.length) {
  console.error("\nSmoke test failed:");
  for (const failure of new Set(failures)) console.error(`- ${failure}`);
  process.exit(1);
}
console.log("\nSmoke test passed");