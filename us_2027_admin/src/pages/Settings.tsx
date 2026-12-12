import { useEffect, useRef, useState, type FormEvent } from 'react'
import { PageHead } from '../components/Layout'
import type { Settings } from '../lib/database.types'
import { useSignedUrls } from '../lib/hooks'
import { BUCKET, errorMessage, supabase } from '../lib/supabase'
import { useToast } from '../lib/toast'

const AUDIO_TYPES: Record<string, string> = { mp3: 'audio/mpeg', m4a: 'audio/mp4', mp4: 'audio/mp4', aac: 'audio/aac' }
const MAX_AUDIO_MB = 15

export function SettingsPage() {
  const toast = useToast()
  const [s, setS] = useState<Settings | null>(null)
  const [busy, setBusy] = useState(false)
  const [songBusy, setSongBusy] = useState(false)
  const songRef = useRef<HTMLInputElement>(null)
  const urls = useSignedUrls([s?.song_path])

  useEffect(() => {
    supabase.from('settings').select('*').eq('id', 1).single().then(({ data, error }) => {
      if (error) toast(errorMessage(error), 'danger')
      setS(data)
    })
  }, [toast])

  const set = <K extends keyof Settings>(k: K, v: Settings[K]) => setS((x) => (x ? { ...x, [k]: v } : x))

  async function save(e: FormEvent) {
    e.preventDefault()
    if (!s) return
    setBusy(true)
    const { data, error } = await supabase.from('settings').update({
      her_name: s.her_name.trim(),
      his_name: s.his_name.trim(),
      unlock_date: s.unlock_date,
      unlock_hint: s.unlock_hint.trim(),
      midnight_mode: s.midnight_mode,
      countdown_seconds: s.countdown_seconds,
    }).eq('id', 1).select().single()
    setBusy(false)
    if (error) return toast(errorMessage(error), 'danger')
    setS(data)
    toast('Settings saved')
  }

  async function uploadSong(file: File) {
    if (!s) return
    const ext = file.name.split('.').pop()?.toLowerCase() ?? ''
    const contentType = AUDIO_TYPES[ext]
    if (!contentType) return toast('Use an MP3, M4A or AAC file.', 'danger')
    if (file.size > MAX_AUDIO_MB * 1024 * 1024) return toast(`The song must be under ${MAX_AUDIO_MB} MB.`, 'danger')
    setSongBusy(true)
    try {
      const path = `audio/${crypto.randomUUID()}.${ext}`
      const up = await supabase.storage.from(BUCKET).upload(path, file, { contentType })
      if (up.error) throw up.error
      const { error } = await supabase.from('settings').update({ song_path: path }).eq('id', 1)
      if (error) {
        await supabase.storage.from(BUCKET).remove([path])
        throw error
      }
      if (s.song_path) await supabase.storage.from(BUCKET).remove([s.song_path])
      set('song_path', path)
      toast('Song uploaded')
    } catch (e) {
      toast(errorMessage(e), 'danger')
    } finally {
      setSongBusy(false)
    }
  }

  async function removeSong() {
    if (!s?.song_path || !window.confirm('Remove the song? The app falls back to its built-in track.')) return
    const { error } = await supabase.from('settings').update({ song_path: null }).eq('id', 1)
    if (error) return toast(errorMessage(error), 'danger')
    await supabase.storage.from(BUCKET).remove([s.song_path])
    set('song_path', null)
    toast('Song removed', 'info')
  }

  if (!s) {
    return (
      <>
        <PageHead title="Settings" />
        <div className="text-center py-5"><div className="spinner-border text-primary" role="status" /></div>
      </>
    )
  }

  return (
    <>
      <PageHead title="Settings" sub={`Content version ${s.content_version.slice(0, 8)} · last change ${new Date(s.updated_at).toLocaleString('en-GB')}`} />
      <form onSubmit={save} className="row g-4">
        <div className="col-12 col-lg-6">
          <section className="card h-100">
            <div className="card-body">
              <h2 className="h5 mb-3"><i className="bi bi-people text-champagne me-2" aria-hidden="true" />The two of you</h2>
              <div className="row g-3">
                <div className="col-12 col-sm-6">
                  <label className="form-label" htmlFor="her">Her name</label>
                  <input id="her" className="form-control" required maxLength={40} value={s.her_name} onChange={(e) => set('her_name', e.target.value)} />
                  <div className="form-text">Shown on the lock screen and in the letter.</div>
                </div>
                <div className="col-12 col-sm-6">
                  <label className="form-label" htmlFor="his">Your name</label>
                  <input id="his" className="form-control" required maxLength={40} value={s.his_name} onChange={(e) => set('his_name', e.target.value)} />
                </div>
              </div>

              <h2 className="h5 mt-4 mb-3"><i className="bi bi-key text-champagne me-2" aria-hidden="true" />The lock</h2>
              <div className="row g-3">
                <div className="col-12 col-sm-5">
                  <label className="form-label" htmlFor="unlock">Secret date</label>
                  <input id="unlock" type="date" className="form-control" required value={s.unlock_date} onChange={(e) => set('unlock_date', e.target.value)} />
                </div>
                <div className="col-12 col-sm-7">
                  <label className="form-label" htmlFor="hint">Question she sees</label>
                  <input id="hint" className="form-control" required maxLength={80} value={s.unlock_hint} onChange={(e) => set('unlock_hint', e.target.value)} />
                </div>
              </div>
              <div className="form-text">She types this date (DD/MM/YYYY) to open the app. Eight wrong tries in 15 minutes pause her for a moment.</div>
            </div>
          </section>
        </div>

        <div className="col-12 col-lg-6">
          <section className="card h-100">
            <div className="card-body">
              <h2 className="h5 mb-3"><i className="bi bi-fire text-champagne me-2" aria-hidden="true" />The fireworks</h2>
              <div className="d-grid gap-2 mb-3">
                {([
                  ['afterChapters', 'After the chapters', 'A countdown starts when she finishes the wish jar. Works on any day.'],
                  ['realTime', 'At real midnight', 'Fireworks wait for 00:00 on 1 January 2027.'],
                ] as const).map(([value, label, help]) => (
                  <label key={value} className={`card p-3 ${s.midnight_mode === value ? 'border-primary' : ''}`} style={{ cursor: 'pointer' }}>
                    <div className="form-check mb-0">
                      <input className="form-check-input" type="radio" name="mode" checked={s.midnight_mode === value} onChange={() => set('midnight_mode', value)} />
                      <span className="form-check-label fw-semibold">{label}</span>
                      <div className="small text-body-secondary">{help}</div>
                    </div>
                  </label>
                ))}
              </div>
              <label className="form-label d-flex justify-content-between" htmlFor="secs">
                <span>Countdown length</span><span className="text-champagne fw-semibold">{s.countdown_seconds}s</span>
              </label>
              <input id="secs" type="range" className="form-range" min={11} max={120} step={1}
                disabled={s.midnight_mode !== 'afterChapters'}
                value={Math.min(s.countdown_seconds, 120)} onChange={(e) => set('countdown_seconds', Number(e.target.value))} />

              <h2 className="h5 mt-4 mb-3"><i className="bi bi-music-note-beamed text-champagne me-2" aria-hidden="true" />Your song</h2>
              {s.song_path ? (
                <>
                  {urls[s.song_path] && <audio controls src={urls[s.song_path]} className="w-100 mb-2" preload="none" />}
                  <div className="d-flex gap-2">
                    <button type="button" className="btn btn-sm btn-outline-secondary" onClick={() => songRef.current?.click()} disabled={songBusy}>Replace</button>
                    <button type="button" className="btn btn-sm btn-outline-danger" onClick={() => void removeSong()} disabled={songBusy}>Remove</button>
                  </div>
                </>
              ) : (
                <button type="button" className="btn btn-outline-primary w-100" onClick={() => songRef.current?.click()} disabled={songBusy}>
                  {songBusy ? <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" /> : <i className="bi bi-upload me-2" aria-hidden="true" />}
                  Upload a song (MP3 / M4A, up to {MAX_AUDIO_MB} MB)
                </button>
              )}
              <input ref={songRef} type="file" accept=".mp3,.m4a,.aac,audio/*" hidden onChange={(e) => {
                const f = e.target.files?.[0]
                e.target.value = ''
                if (f) void uploadSong(f)
              }} />
            </div>
          </section>
        </div>

        <div className="col-12 d-flex justify-content-end">
          <button type="submit" className="btn btn-primary btn-lg px-4" disabled={busy}>
            {busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}Save settings
          </button>
        </div>
      </form>
    </>
  )
}
