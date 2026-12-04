import type { SupabaseClient } from "@supabase/supabase-js";
import { removeEmDashes } from "@/lib/text";

/**
 * Quiet lookbacks across the owner's other topic chats.
 *
 * Separate chats stay separate on screen. Before a reply, related excerpts from
 * earlier conversations are pulled in so Selrano still knows the person across
 * topics. Temporary chats are never included.
 */

export type PastChatHit = {
  threadId: string;
  title: string;
  dateLabel: string;
  role: "user" | "assistant";
  excerpt: string;
};

const STOPWORDS = new Set(
  "a an and are as at be but by can could did do does for from had has have how i if in into is it its just me my no not of on or our please should so tell than that the their then there these they this those to up us was we were what when where which who why will with would you your".split(
    " "
  )
);

const MAX_QUERY_CHARS = 200;
const MAX_EXCERPT_CHARS = 400;
const MAX_HITS = 4;
const MAX_PER_THREAD = 2;
const MAX_THREADS = 3;
const MIN_SEARCH_TOKENS = 2;

/** Words worth searching for; short or empty queries return nothing. */
export function pastChatSearchTerms(query: string): string {
  const words = removeEmDashes(query)
    .toLowerCase()
    .replace(/[^\p{L}\p{N}\s]/gu, " ")
    .split(/\s+/)
    .map((word) => word.trim())
    .filter((word) => word.length > 2 && !STOPWORDS.has(word));
  const unique: string[] = [];
  for (const word of words) {
    if (!unique.includes(word)) unique.push(word);
    if (unique.length >= 8) break;
  }
  // Prefer distinctive words, then OR them so one shared topic word can match
  // an earlier chat without requiring every word from the new question.
  const ranked = [...unique].sort((a, b) => b.length - a.length || a.localeCompare(b));
  const strong = ranked.filter((word) => word.length >= 5);
  if (ranked.length < MIN_SEARCH_TOKENS && strong.length < 1) return "";
  const chosen = (strong.length ? strong : ranked).slice(0, 5);
  return chosen.join(" OR ").slice(0, MAX_QUERY_CHARS);
}

function dateLabel(iso: string) {
  return new Date(iso).toLocaleDateString("en-US", {
    month: "short",
    day: "numeric",
    year: "numeric",
    timeZone: "America/New_York"
  });
}

type Row = {
  thread_id: string;
  role: string;
  content: string;
  created_at: string;
  chat_threads: { title: string; temporary?: boolean | null } | null;
};

function toHits(rows: Row[], excludeThreadId?: string | null): PastChatHit[] {
  const seen = new Map<string, number>();
  const hits: PastChatHit[] = [];
  for (const row of rows) {
    if (row.chat_threads?.temporary) continue;
    if (excludeThreadId && row.thread_id === excludeThreadId) continue;
    const count = seen.get(row.thread_id) || 0;
    if (count >= MAX_PER_THREAD) continue;
    if (seen.size >= MAX_THREADS && !count) continue;
    seen.set(row.thread_id, count + 1);
    hits.push({
      threadId: row.thread_id,
      title: removeEmDashes(row.chat_threads?.title || "a conversation"),
      dateLabel: dateLabel(row.created_at),
      role: row.role === "assistant" ? "assistant" : "user",
      excerpt: removeEmDashes(row.content).replace(/\s+/g, " ").trim().slice(0, MAX_EXCERPT_CHARS)
    });
    if (hits.length >= MAX_HITS) break;
  }
  return hits;
}

/**
 * Related excerpts from earlier conversations, newest first.
 * Returns [] when the query is too thin or nothing matches.
 */
export async function retrievePastChats(
  supabase: SupabaseClient,
  options: { query: string; excludeThreadId?: string | null; limit?: number } = { query: "" }
): Promise<PastChatHit[]> {
  const terms = pastChatSearchTerms(options.query);
  if (!terms) return [];

  try {
    let request = supabase
      .from("chat_messages")
      .select("thread_id, role, content, created_at, chat_threads!inner(title, temporary)")
      .textSearch("content_tsv", terms, { type: "websearch", config: "english" })
      .order("created_at", { ascending: false })
      .limit(20);
    if (options.excludeThreadId) request = request.neq("thread_id", options.excludeThreadId);
    const { data, error } = await request;
    if (error) {
      console.error("[past-chats] search failed", error.message);
      return [];
    }
    return toHits((data || []) as unknown as Row[], options.excludeThreadId).slice(0, options.limit ?? MAX_HITS);
  } catch (error) {
    console.error("[past-chats] retrieval failed", error);
    return [];
  }
}

/** Compact system-context block for the model. */
export function formatPastChatContext(hits: PastChatHit[]): string {
  if (!hits.length) return "";
  const lines = hits.map((hit, index) => {
    const who = hit.role === "user" ? "The user said" : "You said";
    return `[C${index + 1}] From "${hit.title}" (${hit.dateLabel}). ${who}: ${hit.excerpt}`;
  });
  return (
    "Related excerpts from the user's earlier topic chats. Separate chats stay separate, but these are part of the same relationship. Use them when they help; do not invent details that are not here. When part of your answer relies on one, put its label after that sentence, like <claim> [C1].\n" +
    lines.join("\n")
  );
}

/** Plain tool-style digest for the activity trail and later turns. */
export function formatPastChatDigest(hits: PastChatHit[]): string {
  return hits
    .map((hit) => {
      const who = hit.role === "user" ? "User" : "Selrano";
      return `"${hit.title}" (${hit.dateLabel}): ${who}: ${hit.excerpt}`;
    })
    .join("\n");
}
