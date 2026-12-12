import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { PageHead } from '../components/Layout'
import type { Memory, QuizQuestion, Settings } from '../lib/database.types'
import { errorMessage, supabase } from '../lib/supabase'
import { useToast } from '../lib/toast'

type Data = {
  settings: Settings
  memories: Pick<Memory, 'id' | 'title' | 'hero' | 'scratch'>[]
  quiz: Pick<QuizQuestion, 'id' | 'reward_memory_id'>[]
  wishes: number
  headlines: number
}

const NEW_YEAR = new Date(2027, 0, 1)

export function Overview() {
  const toast = useToast()
  const [d, setD] = useState<Data | null>(null)

  useEffect(() => {
    void (async () => {
      const [s, m, q, w, h] = await Promise.all([
        supabase.from('settings').select('*').eq('id', 1).single(),
        supabase.from('memories').select('id, title, hero, scratch'),
        supabase.from('quiz_questions').select('id, reward_memory_id'),
        supabase.from('his_wishes').select('id', { count: 'exact', head: true }),
        supabase.from('month_headlines').select('headline').neq('headline', ''),
      ])
      const err = s.error ?? m.error ?? q.error ?? w.error ?? h.error
      if (err) toast(errorMessage(err), 'danger')
      if (s.data) {
        setD({ settings: s.data, memories: m.data ?? [], quiz: q.data ?? [], wishes: w.count ?? 0, headlines: h.data?.length ?? 0 })
      }
    })()
  }, [toast])

  const [days] = useState(() => Math.max(0, Math.ceil((NEW_YEAR.getTime() - Date.now()) / 86_400_000)))

  if (!d) {
    return (
      <>
        <PageHead title="Overview" />
        <div className="text-center py-5"><div className="spinner-border text-primary" role="status" /></div>
      </>
    )
  }

  const { settings: s, memories, quiz } = d
  const heroes = memories.filter((m) => m.hero).length
  const titled = memories.filter((m) => m.title.trim()).length
  const checks: { ok: boolean; label: string; hint: string; to: string }[] = [
    { ok: s.her_name.trim() !== '' && s.her_name !== 'My Love', label: 'Her name', hint: `Currently “${s.her_name}”`, to: '/settings' },
    { ok: memories.length >= 12, label: 'At least 12 photos', hint: `${memories.length} uploaded`, to: '/photos' },
    { ok: memories.length > 0 && titled === memories.length, label: 'Every photo has a title', hint: `${titled} of ${memories.length}`, to: '/photos' },
    { ok: heroes >= 6, label: '6+ hero photos for the fireworks', hint: `${heroes} heroes`, to: '/photos' },
    { ok: memories.some((m) => m.scratch), label: 'A scratch-card surprise', hint: 'Mark one photo as scratch', to: '/photos' },
    { ok: quiz.length >= 3 && quiz.every((q) => q.reward_memory_id), label: 'Quiz with reward photos', hint: `${quiz.length} questions, ${quiz.filter((q) => q.reward_memory_id).length} with rewards`, to: '/quiz' },
    { ok: s.letter.trim().split(/\s+/).length >= 40, label: 'The letter (40+ words)', hint: s.letter.trim() ? 'Drafted' : 'Not written yet', to: '/words' },
    { ok: d.headlines === 12, label: 'All 12 month headlines', hint: `${d.headlines} of 12`, to: '/words' },
    { ok: d.wishes > 0, label: 'Your wishes in the jar', hint: `${d.wishes} wishes`, to: '/words' },
    { ok: Boolean(s.song_path), label: 'Your song', hint: s.song_path ? 'Uploaded' : 'Using the built-in track', to: '/settings' },
  ]
  const done = checks.filter((c) => c.ok).length

  return (
    <>
      <PageHead title="Overview" sub={`Everything you change here reaches ${s.her_name}'s phone the next time the app opens.`} />

      <div className="row g-3 mb-4">
        {[
          [days, days === 1 ? 'day to go' : 'days to go'],
          [memories.length, 'photos'],
          [quiz.length, 'questions'],
          [`${done}/${checks.length}`, 'ready'],
        ].map(([num, lbl]) => (
          <div className="col-6 col-md-3" key={lbl}>
            <div className="card stat h-100"><div className="card-body">
              <div className="num">{num}</div>
              <div className="lbl mt-1">{lbl}</div>
            </div></div>
          </div>
        ))}
      </div>

      <div className="row g-4">
        <div className="col-12 col-lg-7">
          <section className="card">
            <div className="card-body">
              <div className="d-flex justify-content-between align-items-center mb-2">
                <h2 className="h5 mb-0">Gift checklist</h2>
                <span className="small text-body-secondary">{Math.round((done / checks.length) * 100)}%</span>
              </div>
              <div className="progress mb-3" style={{ height: 6 }} role="progressbar" aria-valuenow={done} aria-valuemin={0} aria-valuemax={checks.length}>
                <div className="progress-bar" style={{ width: `${(done / checks.length) * 100}%` }} />
              </div>
              {checks.map((c) => (
                <Link key={c.label} to={c.to} className="check-row text-decoration-none text-body">
                  <i className={`bi ${c.ok ? 'bi-check-circle-fill text-success' : 'bi-circle text-body-secondary'}`} aria-hidden="true" />
                  <div className="flex-grow-1">
                    <div className={c.ok ? '' : 'fw-semibold'}>{c.label}</div>
                    <div className="small text-body-secondary">{c.hint}</div>
                  </div>
                  <i className="bi bi-chevron-right text-body-secondary" aria-hidden="true" />
                  <span className="visually-hidden">{c.ok ? 'done' : 'to do'}</span>
                </Link>
              ))}
            </div>
          </section>
        </div>
        <div className="col-12 col-lg-5">
          <section className="card">
            <div className="card-body">
              <h2 className="h5">How it reaches her phone</h2>
              <ol className="small text-body-secondary ps-3 mb-0 d-grid gap-2">
                <li>She opens the app and types the secret date: <span className="text-champagne">{s.unlock_hint}</span></li>
                <li>The app downloads the photos, the song and the words, then keeps a copy so it works offline at midnight.</li>
                <li>Edits you make later arrive the next time the app opens with internet.</li>
                <li>
                  Fireworks: <span className="text-champagne">{s.midnight_mode === 'afterChapters' ? `a ${s.countdown_seconds}s countdown after the wish jar` : 'at real midnight'}</span>.
                </li>
              </ol>
            </div>
          </section>
        </div>
      </div>
    </>
  )
}
