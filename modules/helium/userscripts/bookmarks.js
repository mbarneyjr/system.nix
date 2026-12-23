const bookmarkBarId = "1";

async function ensureEntries(parentId, entries) {
  const existing = await chrome.bookmarks.getChildren(parentId);
  for (const entry of entries) {
    if (entry.children) {
      const folder =
        existing.find((node) => !node.url && node.title === entry.title) ??
        (await chrome.bookmarks.create({ parentId, title: entry.title }));
      await ensureEntries(folder.id, entry.children);
    } else if (!existing.some((node) => node.url === new URL(entry.url).href)) {
      await chrome.bookmarks.create({ parentId, title: entry.title, url: entry.url });
    }
  }
}

async function ensureBookmarks() {
  const response = await fetch(chrome.runtime.getURL("bookmarks.json"));
  await ensureEntries(bookmarkBarId, await response.json());
}

function run() {
  navigator.locks.request("bookmarks", ensureBookmarks);
}

chrome.runtime.onStartup.addListener(run);
chrome.runtime.onInstalled.addListener(run);
