// The page built from the records of tests/page/records/, served at SITE_URL.
const { test, expect } = require("@playwright/test");

const SITE_URL = process.env.SITE_URL;

// Opens the page, and waits until the viewer has shown the table of the jobs in its panel.
async function open(page) {
  await page.goto(SITE_URL);
  await page.waitForFunction(
    () => document.querySelector("perspective-viewer").getPanelNames?.().length > 0,
  );
  await page.evaluate(() => document.querySelector("perspective-viewer").flush());
}

// The number of rows that the viewer shows.
function rowsShown(page) {
  return page.evaluate(async () => {
    const view = await document.querySelector("perspective-viewer").getView();
    return view.num_rows();
  });
}

test("loads with no error and no request outside its origin", async ({ page }) => {
  const errors = [];
  const outside = [];
  page.on("console", (message) => {
    if (message.type() === "error") {
      errors.push(message.text());
    }
  });
  page.on("pageerror", (error) => errors.push(error.message));
  page.context().on("request", (request) => {
    if (new URL(request.url()).origin !== new URL(SITE_URL).origin) {
      outside.push(request.url());
    }
  });
  await open(page);
  expect(errors).toEqual([]);
  expect(outside).toEqual([]);
});

test("refuses a request outside its origin", async ({ page }) => {
  await open(page);
  const directive = await page.evaluate(
    () =>
      new Promise((resolve) => {
        document.addEventListener("securitypolicyviolation", (event) =>
          resolve(event.effectiveDirective),
        );
        fetch("https://example.com/").catch(() => {});
      }),
  );
  expect(directive).toBe("connect-src");
});

test("the table jobs has the rows of the records", async ({ page }) => {
  await open(page);
  const table = await page.evaluate(async () => {
    const table = await document.querySelector("perspective-viewer").getTable();
    const view = await table.view({ sort: [["job_id", "asc"]] });
    const columns = await view.to_columns();
    await view.delete();
    return { schema: await table.schema(), columns };
  });
  expect(table.schema).toEqual({
    repository: "string",
    workflow: "string",
    run: "string",
    attempt: "integer",
    attempt_start: "datetime",
    job_id: "string",
    job: "string",
    event: "string",
    branch: "string",
    commit: "string",
    conclusion: "string",
    start: "datetime",
    end: "datetime",
  });
  expect(table.columns.job_id).toEqual([
    "57123456781",
    "57123456782",
    "57123456783",
    "57223456781",
    "57223456782",
    "57323456785",
    "57323456786",
  ]);
  expect(table.columns.run[0]).toBe("20123456789");
  expect(table.columns.attempt[3]).toBe(2);
  expect(table.columns.job[2]).toBe("build (ubuntu, x64)");
  expect(table.columns.attempt_start[3]).toBe(Date.parse("2026-12-17T08:00:00Z"));
  expect(table.columns.start[3]).toBe(Date.parse("2026-12-16T09:00:10Z"));
  expect(table.columns.end[0]).toBe(Date.parse("2026-12-16T09:12:40Z"));
  expect(table.columns.branch[6]).toBe("");
  expect(table.columns.end[6]).toBeNull();
});

test("shows the last collection and warns that it is more than 24 hours old", async ({ page }) => {
  await page.clock.setFixedTime(new Date("2026-12-18T18:23:06Z"));
  await open(page);
  await expect(page.locator("#last-collection")).toHaveText("2026-12-17T18:23:05.000Z");
  await expect(page.locator("#stale")).toBeVisible();
});

test("shows no warning within 24 hours of the last collection", async ({ page }) => {
  await page.clock.setFixedTime(new Date("2026-12-18T18:23:04Z"));
  await open(page);
  await expect(page.locator("#last-collection")).toHaveText("2026-12-17T18:23:05.000Z");
  await expect(page.locator("#stale")).toBeHidden();
});

test("restores an expression column and a filter", async ({ page }) => {
  await open(page);
  expect(await rowsShown(page)).toBe(7);
  // The jobs measured in their attempt, without the copy of a partial re-run.
  await page.evaluate(() =>
    document.querySelector("perspective-viewer").restore({
      expressions: { measured: '"start" >= "attempt_start"' },
      filter: [["measured", "==", true]],
    }),
  );
  expect(await rowsShown(page)).toBe(6);
});
