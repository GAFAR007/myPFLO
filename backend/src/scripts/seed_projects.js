const { connectToDatabase, disconnectFromDatabase } = require("../config/database");
const { requireEnv } = require("../config/env");
const Project = require("../models/project");

// Maintained records use the existing API model. This script never deletes
// migrated or admin-managed projects, and --dry-run performs no writes.
const maintained = [
  {
    title: "GafExpress",
    subtitle: "Communication • Social • Business Platform",
    description: "A multi-feature platform combining real-time communication, social experiences, business tools, operational workflows, and account-based services in one product ecosystem.",
    url: "https://gafarsexpress.gafarstechnologies.com/",
    tags: ["Flutter", "Node.js", "MongoDB", "Real-time", "Social", "Business"],
    isActive: true,
  },
  {
    title: "Focus Mission",
    legacySupabaseId: "manual-focus-mission",
    subtitle: "Flutter Web • MongoDB • Learning Platform",
    description: "A role-based learning platform with student, teacher, and mentor workspaces, mission-driven progress flows, analytics, and a Render-hosted MongoDB backend.",
    url: "https://flexiblelearning.gafarstechnologies.com/",
    tags: ["Flutter", "MongoDB", "Education", "Analytics"],
    isActive: true,
  },
  // Farm Research Platform is migration/admin-owned. Change its order if it
  // exists, but do not invent a URL or create a second record.
  { title: "Farm Research Platform", orderOnly: true },
  {
    title: "Gafars Technologies Portfolio",
    subtitle: "Flutter Web • MongoDB • Netlify",
    description: "Admin-managed portfolio platform with a Render-hosted MongoDB API, Cloudinary uploads, and a Netlify-hosted Flutter web frontend.",
    url: "https://gafarstechnologies.com",
    tags: ["Flutter", "Portfolio", "MongoDB", "Render", "Netlify", "Web"],
    isActive: true,
  },
];

function matches(project, target) {
  const title = (project.title || "").trim().toLowerCase();
  const url = (project.url || "").trim().replace(/\/$/, "").toLowerCase();
  return title === target.title.toLowerCase() ||
    (target.url && url === target.url.replace(/\/$/, "").toLowerCase()) ||
    (target.legacySupabaseId && project.legacySupabaseId === target.legacySupabaseId);
}

async function run() {
  requireEnv("MONGODB_URI");
  const dryRun = process.argv.includes("--dry-run");
  await connectToDatabase();
  const existing = await Project.find({});
  const matchedIds = new Set();
  const plans = maintained.map((target) => {
    const candidates = existing.filter((project) => matches(project, target));
    if (candidates.length > 1) {
      throw new Error(`Multiple ${target.title} records match title/URL; resolve duplicates before seeding.`);
    }
    const candidate = candidates[0];
    if (candidate) {
      const id = candidate._id.toString();
      if (matchedIds.has(id)) throw new Error(`One record matches multiple maintained projects: ${id}`);
      matchedIds.add(id);
    }
    return { target, candidate };
  });

  const others = existing.filter((project) => !matchedIds.has(project._id.toString()));
  const lowestOtherOrder = others.length
    ? Math.min(...others.map((project) => Number(project.sortOrder) || 0)) : 0;
  const firstOrder = lowestOtherOrder - maintained.length;
  const summary = [];
  for (const [index, { target, candidate }] of plans.entries()) {
    if (target.orderOnly && !candidate) continue;
    const { orderOnly, ...fields } = target;
    const update = target.orderOnly
      ? { sortOrder: firstOrder + index }
      : { ...fields, sortOrder: firstOrder + index };
    // An admin may have deliberately unpublished an existing project.
    if (candidate) delete update.isActive;
    summary.push({ title: target.title, action: candidate ? "update" : "create",
      sortOrder: update.sortOrder, id: candidate?._id.toString() });
    if (!dryRun) {
      if (candidate) await Project.updateOne({ _id: candidate._id }, { $set: update });
      else await Project.create(update);
    }
  }
  console.log(JSON.stringify({ dryRun, projects: summary }, null, 2));
}

run().catch((error) => {
  console.error(error);
  process.exitCode = 1;
}).finally(async () => {
  await disconnectFromDatabase();
});
