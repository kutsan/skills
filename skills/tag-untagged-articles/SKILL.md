---
name: tag-untagged-articles
description: Tag the untagged articles in a read-later app, such as GoodLinks, with one tag each from the closed taxonomy in tags.json.
argument-hint: "[app]"
disable-model-invocation: true
---

# Tag untagged articles

Give each untagged article in a read-later app **exactly one** tag from [tags.json](tags.json), a closed taxonomy that the user owns and every app shares. It maps each tag to a description of what belongs there, and a `/` in a tag separates parent from child.

Work in the app the user names. If they name none, use the connected app that passes the first check below, or ask when several do.

## Preconditions

If a check fails, stop, report which one, and change nothing.

1. **The app's tools can do three things**: list its untagged articles, read an article's content, and add a tag to an article. If one is missing, say which, along with any setup listed under [Apps](#apps).
2. **`tags.json` is a valid, non-empty JSON object** of tag names and descriptions. If it isn't, ask the user to fix it, since the taxonomy is theirs to write.

## Workflow

1. **Fetch** at most 20 untagged articles. Work only on those.
2. **Classify** each article by reading it, or its title and summary when the body can't be read. Match its primary topic against the tag descriptions, which are the source of truth:
   - The most specific tag wins: take the deepest one that fits, and a parent only when no child does.
   - When two still fit, take the one whose description matches the topic most narrowly.
3. **Handle misfits.** A tag doesn't fit when its description would need meaningful stretching, not just imperfect overlap. Propose a new tag if you can write a description that overlaps no existing one. Otherwise, skip the article.
4. **Confirm** everything at once. Show each article's title, URL, and tag, or `skip` with a one-line reason, and mark those classified without the body. List each proposed tag with its description. Wait for explicit confirmation; an article whose new tag is declined stays untagged.
5. **Apply** the confirmed tag to each article, spelled exactly as confirmed. If the app rejects or changes the spelling, stop and report it.
6. **Report** the count per tag, skips with reasons, failures, and how many untagged articles remain. If any do, tell the user to run this again. End with the new tags as a JSON snippet for the user to add to `tags.json` in the `kutsan/skills` repository, since the installed copy is read-only.

## Apps

What an app's tools don't tell you. An app without an entry works too, as long as it passes the first check.

- **GoodLinks**: its official `goodlinks` MCP server runs with `/Applications/GoodLinks.app/Contents/MacOS/CLI/goodlinks mcp-server`, and needs GoodLinks open with **Settings > API** turned on. Untagged articles are in the `untagged` list. A `/` nests tags, and a new tag is created on first use.
