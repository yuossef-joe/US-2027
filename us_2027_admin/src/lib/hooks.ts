import { useEffect, useState } from 'react'
import { signedUrls } from './supabase'

/** Signed URLs for a list of private storage paths. */
export function useSignedUrls(paths: (string | null | undefined)[]) {
  const [urls, setUrls] = useState<Record<string, string>>({})
  const list = paths.filter((p): p is string => Boolean(p))
  const key = list.join('|')

  useEffect(() => {
    if (!key) return
    let alive = true
    signedUrls(key.split('|'))
      .then((u) => alive && setUrls((prev) => ({ ...prev, ...u })))
      .catch(() => {})
    return () => {
      alive = false
    }
  }, [key])

  return urls
}

export function formatDate(iso: string, opts: Intl.DateTimeFormatOptions = { day: 'numeric', month: 'short', year: 'numeric' }) {
  const [y, m, d] = iso.split('-').map(Number)
  return new Date(y, m - 1, d).toLocaleDateString('en-GB', opts)
}

export function confirmDelete(what: string) {
  return window.confirm(`Delete ${what}? This can't be undone.`)
}

export const MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December']
