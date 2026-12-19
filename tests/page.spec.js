// The page built from the records of tests/page/records/, served at SITE_URL.
const fs = require("node:fs");
const path = require("node:path");
const { test, expect } = require("@playwright/test");

const SITE_URL = process.env.SITE_URL;

// The names of the predefined views, from their files in views/, in alphabetical order.
const VIEWS = fs
  .readdirSync("views")
  .map((file) => path.basename(file, ".json"))
  .sort();

// The predefined view `name`, as its file holds it.
function viewFile(name) {
  return fs.readFileSync(path.join("views", `${name}.json`), "utf8");
}

// The date-time `2026-12-${iso}Z`, in milliseconds since the epoch.
function time(iso) {
  return Date.parse(`2026-12-${iso}Z`);
}

// The errors that the page reports from now on.
function errorsOf(page) {
  const errors = [];
  page.on("console", (message) => {
    if (message.type() === "error") {
      errors.push(message.text());
    }
  });
  page.on("pageerror", (error) => errors.push(error.message));
  return errors;
}

// Opens the page, and waits until the viewer has shown the table of the jobs in its panel.
async function open(page) {
  await page.goto(SITE_URL);
  await page.waitForFunction(
    () => document.querySelector("perspective-viewer").getPanelNames?.().length > 0,
  );
  await page.evaluate(() => document.querySelector("perspective-viewer").flush());
}

// The state of the workspace of the viewer.
function workspace(page) {
  return page.evaluate(() => document.querySelector("perspective-viewer").saveWorkspace());
}

// Resets the viewer to the default view of the table, with no expression column.
function reset(page) {
  return page.evaluate(() => document.querySelector("perspective-viewer").reset(true));
}

// Chooses the predefined view `name`, and waits until the viewer shows it.
async function choose(page, name) {
  await reset(page);
  await page.selectOption("#view", name);
  await expect.poll(() => workspace(page)).toEqual(JSON.parse(viewFile(name)));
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
  const errors = errorsOf(page);
  const outside = [];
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
  // The rows of the records, sorted by job_id, with each date-time in milliseconds since the epoch.
  const c1 = "1".repeat(40);
  const c2 = "2".repeat(40);
  const c3 = "3".repeat(40);
  const c4 = "4".repeat(40);
  const c5 = "5".repeat(40);
  const c6 = "6".repeat(40);
  const c7 = "7".repeat(40);
  const checks = ".github/workflows/checks.yml";
  expect(table.columns).toEqual({
    repository: [
      "sic",
      "sic",
      "devkit",
      "sic",
      "sic",
      "metrics",
      "sic",
      "devkit",
      "sic",
      "sic",
      "sic",
    ],
    workflow: [
      checks,
      checks,
      checks,
      checks,
      checks,
      ".github/workflows/collect.yml",
      checks,
      checks,
      ".github/workflows/pages.yml",
      checks,
      checks,
    ],
    run: [
      "20123456789",
      "20123456789",
      "20123456790",
      "20123456789",
      "20123456789",
      "20223456791",
      "20223456792",
      "20223456793",
      "20223456794",
      "20223456795",
      "20223456796",
    ],
    attempt: [1, 1, 1, 2, 2, 1, 1, 1, 1, 1, 1],
    attempt_start: [
      time("16T09:00:01"),
      time("16T09:00:01"),
      time("16T10:00:00"),
      time("17T08:00:00"),
      time("17T08:00:00"),
      time("17T06:23:30"),
      time("17T11:00:00"),
      time("17T12:00:00"),
      time("17T13:00:00"),
      time("17T14:00:00"),
      time("17T15:00:00"),
    ],
    job_id: [
      "57123456781",
      "57123456782",
      "57123456783",
      "57223456781",
      "57223456782",
      "57323456785",
      "57323456786",
      "57323456787",
      "57323456788",
      "57323456789",
      "57323456790",
    ],
    job: [
      "flake / checks",
      "flake / check-lean",
      "build (ubuntu, x64)",
      "flake / checks",
      "flake / check-lean",
      "collect",
      "flake / checks",
      "flake / checks",
      "build",
      "flake / checks",
      "flake / checks",
    ],
    event: [
      "push",
      "push",
      "pull_request",
      "push",
      "push",
      "schedule",
      "pull_request",
      "push",
      "push",
      "workflow_dispatch",
      "push",
    ],
    branch: [
      "main",
      "main",
      "feature",
      "main",
      "main",
      "main",
      "",
      "main",
      "main",
      "main",
      "feature",
    ],
    commit: [c1, c1, c2, c1, c1, c3, c4, c5, c6, c6, c7],
    conclusion: [
      "success",
      "failure",
      "success",
      "success",
      "success",
      "success",
      "cancelled",
      "success",
      "success",
      "success",
      "success",
    ],
    start: [
      time("16T09:00:10"),
      time("16T09:00:12"),
      time("16T10:00:05"),
      time("16T09:00:10"),
      time("17T08:00:09"),
      time("17T06:23:40"),
      time("17T11:00:04"),
      time("17T12:00:05"),
      time("17T13:00:05"),
      time("17T14:00:05"),
      time("17T15:00:05"),
    ],
    end: [
      time("16T09:12:40"),
      time("16T09:30:00"),
      time("16T10:03:05"),
      time("16T09:12:40"),
      time("17T08:25:00"),
      time("17T06:25:10"),
      null,
      time("17T12:05:05"),
      time("17T13:02:05"),
      time("17T14:10:05"),
      time("17T15:10:05"),
    ],
  });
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
  await reset(page);
  expect(await rowsShown(page)).toBe(11);
  // The jobs measured in their attempt, without the copy of a partial re-run.
  await page.evaluate(() =>
    document.querySelector("perspective-viewer").restore({
      expressions: { measured: '"start" >= "attempt_start"' },
      filter: [["measured", "==", true]],
    }),
  );
  expect(await rowsShown(page)).toBe(10);
});

test("lists the predefined views and restores the first at load", async ({ page }) => {
  await open(page);
  expect(await page.locator("#view option").allTextContents()).toEqual(VIEWS);
  expect(await workspace(page)).toEqual(JSON.parse(viewFile(VIEWS[0])));
});

test("restores each predefined view that the reader chooses, with no error", async ({ page }) => {
  const errors = errorsOf(page);
  await open(page);
  for (const name of VIEWS) {
    await choose(page, name);
  }
  expect(errors).toEqual([]);
});

test("the view job-run-time shows the run time of each job measured in its attempt", async ({
  page,
}) => {
  await open(page);
  await choose(page, "job-run-time");
  const columns = await page.evaluate(async () => {
    const view = await document.querySelector("perspective-viewer").getView();
    return view.to_columns();
  });
  // The successful jobs of the pushes of sic on main of the workflow checks.yml, one series per
  // job, without the copy of flake / checks that the partial re-run of the attempt 2 holds.
  expect(columns).toEqual({
    "flake / check-lean|start": [null, time("17T08:00:09")],
    "flake / check-lean|run time (s)": [null, 1491],
    "flake / checks|start": [time("16T09:00:10"), null],
    "flake / checks|run time (s)": [750, null],
  });
});

test("the view job-run-time draws each measure as a point, each job against its own scale", async ({
  page,
}) => {
  await open(page);
  await choose(page, "job-run-time");
  const { plugin, plugin_config } = (await workspace(page)).panels.jobs;
  expect(plugin).toBe("X/Y Scatter");
  expect(plugin_config.facet_mode ?? "grid").toBe("grid");
  expect(plugin_config.facet_axis_mode).toBe("independent_y");
});

test("exports the view as a file that restores it", async ({ page }) => {
  await open(page);
  await choose(page, "job-run-time");
  const [download] = await Promise.all([page.waitForEvent("download"), page.click("#export")]);
  expect(download.suggestedFilename()).toBe("job-run-time.json");
  const exported = JSON.parse(fs.readFileSync(await download.path(), "utf8"));
  expect(exported).toEqual(JSON.parse(viewFile("job-run-time")));
  await reset(page);
  await page.evaluate(
    (workspace) => document.querySelector("perspective-viewer").restoreWorkspace(workspace),
    exported,
  );
  expect(await workspace(page)).toEqual(exported);
});
