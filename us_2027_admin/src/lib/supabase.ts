import { createClient } from '@supabase/supabase-js'
import type { Database } from './database.types'

const url = import.meta.env.VITE_SUPABASE_URL as string | undefined
const key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY as string | undefined

if (!url || !key) {
  throw new Error('Missing VITE_SUPABASE_URL / VITE_SUPABASE_PUBLISHABLE_KEY. Copy .env.example to .env.local.')
}

export const supabase = createClient<Database>(url, key, {
  auth: { persistSession: true, autoRefreshToken: true },
})

export const BUCKET = 'gift'

/** Signed URLs for private files, cached until shortly before they expire. */
const urlCache = new Map<string, { url: string; expires: number }>()
const TTL_SECONDS = 60 * 60

export async function signedUrls(paths: string[]): Promise<Record<string, string>> {
  const now = Date.now()
  const out: Record<string, string> = {}
  const missing: string[] = []
  for (const p of new Set(paths)) {
    const hit = urlCache.get(p)
    if (hit && hit.expires > now) out[p] = hit.url
    else missing.push(p)
  }
  if (missing.length) {
    const { data, error } = await supabase.storage.from(BUCKET).createSignedUrls(missing, TTL_SECONDS)
    if (error) throw error
    for (const item of data ?? []) {
      if (item.path && item.signedUrl) {
        out[item.path] = item.signedUrl
        urlCache.set(item.path, { url: item.signedUrl, expires: now + (TTL_SECONDS - 120) * 1000 })
      }
    }
  }
  return out
}

export function forgetSignedUrl(path: string) {
  urlCache.delete(path)
}

/** Turns Supabase/Postgrest errors into a readable sentence. */
export function errorMessage(e: unknown): string {
  if (e && typeof e === 'object' && 'message' in e) return String((e as { message: unknown }).message)
  return String(e)
}
