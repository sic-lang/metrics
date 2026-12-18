import "./@perspective-dev/viewer/dist/cdn/perspective-viewer.js";
import "./@perspective-dev/viewer-datagrid/dist/cdn/perspective-viewer-datagrid.js";
import "./@perspective-dev/viewer-charts/dist/cdn/perspective-viewer-charts.js";
import perspective from "./@perspective-dev/client/dist/cdn/perspective.js";

// The identifiers run and job_id are strings, since they exceed the 32-bit integers of Perspective
// and are not quantities.
const JOBS_SCHEMA = {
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
};

const COLLECTIONS_SCHEMA = {
  start: "datetime",
  end: "datetime",
  jobs: "integer",
};

// The age of the last collection beyond which the page warns that the collection may have stopped.
const STALE_AFTER_MS = 24 * 60 * 60 * 1000;

// The indentation of the JSON files that devkit generates, which the check views requires of each
// predefined view.
const JSON_INDENT = 2;

async function fetchOk(url) {
  const response = await fetch(url);
  if (!response.ok) {
    throw new Error(`${url}: ${response.status} ${response.statusText}`);
  }
  return response;
}

async function fetchText(url) {
  return (await fetchOk(url)).text();
}

async function fetchJson(url) {
  return (await fetchOk(url)).json();
}

// The table of the file `${name}.csv`, which is empty before the first record.
async function loadTable(worker, name, schema) {
  const table = await worker.table(schema, { name });
  const text = await fetchText(`${name}.csv`);
  if (text !== "") {
    await table.update(text, { format: "csv" });
  }
  return table;
}

// The start of the last collection, in milliseconds since the epoch, or undefined without one.
async function lastCollectionStart(collections) {
  const view = await collections.view({ columns: ["start"], sort: [["start", "desc"]] });
  const { start } = await view.to_columns({ end_row: 1 });
  await view.delete();
  return start[0];
}

// Shows the start of the last collection, and the warning when it is too old or missing.
function showLastCollection(start) {
  const time = document.getElementById("last-collection");
  if (start === undefined) {
    time.textContent = "none";
  } else {
    time.dateTime = time.textContent = new Date(start).toISOString();
  }
  document.getElementById("stale").hidden =
    start !== undefined && Date.now() - start <= STALE_AFTER_MS;
}

// Restores the predefined view `name`, from `views/${name}.json`.
async function restoreView(viewer, name) {
  await viewer.restoreWorkspace(await fetchJson(`views/${name}.json`));
}

// Downloads the state of the workspace as `${name}.json`, formatted as the views of the repository.
async function exportView(viewer, name) {
  const workspace = await viewer.saveWorkspace();
  const text = `${JSON.stringify(workspace, null, JSON_INDENT)}\n`;
  const url = URL.createObjectURL(new Blob([text], { type: "application/json" }));
  const link = document.createElement("a");
  link.href = url;
  link.download = `${name}.json`;
  link.click();
  URL.revokeObjectURL(url);
}

const worker = await perspective.worker();
await loadTable(worker, "jobs", JOBS_SCHEMA);
const collections = await loadTable(worker, "collections", COLLECTIONS_SCHEMA);
showLastCollection(await lastCollectionStart(collections));
const viewer = document.querySelector("perspective-viewer");
await viewer.load(worker);
const select = document.getElementById("view");
for (const name of await fetchJson("views/index.json")) {
  select.add(new Option(name));
}
await restoreView(viewer, select.value);
select.addEventListener("change", () => restoreView(viewer, select.value));
document.getElementById("export").addEventListener("click", () => exportView(viewer, select.value));
