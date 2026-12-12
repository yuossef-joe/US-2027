import { useCallback, useEffect, useState } from 'react'
import { PageHead } from '../components/Layout'
import type { Wish } from '../lib/database.types'
import { MONTHS, confirmDelete } from '../lib/hooks'
import { errorMessage, supabase } from '../lib/supabase'
import { useToast } from '../lib/toast'

const MAX_WISHES = 5

export function Words() {
  return (
    <>
      <PageHead title="Words" sub="The letter she opens after midnight, the month headlines and your wishes for the jar." />
      <div className="row g-4">
        <div className="col-12 col-xl-7"><LetterCard /></div>
        <div className="col-12 col-xl-5 d-grid gap-4 align-content-start">
          <WishesCard />
          <HeadlinesCard />
        </div>
      </div>
    </>
  )
}

function LetterCard() {
  const toast = useToast()
  const [letter, setLetter] = useState<string | null>(null)
  const [signature, setSignature] = useState('')
  const [hisName, setHisName] = useState('')
  const [herName, setHerName] = useState('')
  const [tab, setTab] = useState<'write' | 'preview'>('write')
  const [busy, setBusy] = useState(false)

  useEffect(() => {
    supabase.from('settings').select('letter, signature, his_name, her_name').eq('id', 1).single().then(({ data, error }) => {
      if (error) toast(errorMessage(error), 'danger')
      setLetter(data?.letter ?? '')
      setSignature(data?.signature ?? '')
      setHisName(data?.his_name ?? '')
      setHerName(data?.her_name ?? '')
    })
  }, [toast])

  async function save() {
    setBusy(true)
    const { error } = await supabase.from('settings').update({ letter: letter ?? '', signature: signature.trim() }).eq('id', 1)
    setBusy(false)
    if (error) toast(errorMessage(error), 'danger')
    else toast('Letter saved')
  }

  const words = letter?.trim() ? letter.trim().split(/\s+/).length : 0

  return (
    <section className="card h-100">
      <div className="card-header bg-transparent d-flex align-items-center justify-content-between">
        <h2 className="h5 mb-0"><i className="bi bi-envelope-heart text-champagne me-2" aria-hidden="true" />The letter</h2>
        <div className="btn-group btn-group-sm" role="group" aria-label="Mode">
          <button type="button" className={`btn ${tab === 'write' ? 'btn-primary' : 'btn-outline-secondary'}`} onClick={() => setTab('write')}>Write</button>
          <button type="button" className={`btn ${tab === 'preview' ? 'btn-primary' : 'btn-outline-secondary'}`} onClick={() => setTab('preview')}>Preview</button>
        </div>
      </div>
      <div className="card-body">
        {letter === null ? (
          <div className="placeholder-glow"><span className="placeholder col-12" style={{ height: 240 }} /></div>
        ) : tab === 'write' ? (
          <>
            <label htmlFor="letter" className="visually-hidden">Letter</label>
            <textarea id="letter" className="form-control font-serif" rows={14} maxLength={4000}
              placeholder={`Dear ${herName || 'you'},\n\n…`} value={letter} onChange={(e) => setLetter(e.target.value)} />
            <div className="d-flex justify-content-between small text-body-secondary mt-1">
              <span>Blank lines become paragraphs.</span>
              <span>{words} words</span>
            </div>
            <label htmlFor="signature" className="form-label mt-3">Signed</label>
            <input id="signature" className="form-control" maxLength={60} value={signature} onChange={(e) => setSignature(e.target.value)} />
          </>
        ) : (
          <div className="letter-preview">
            {letter || <span className="text-secondary">Nothing written yet.</span>}
            <div className="sig">{signature}<br />{hisName}</div>
          </div>
        )}
      </div>
      <div className="card-footer bg-transparent text-end">
        <button type="button" className="btn btn-primary" onClick={() => void save()} disabled={busy || letter === null}>
          {busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}Save letter
        </button>
      </div>
    </section>
  )
}

function WishesCard() {
  const toast = useToast()
  const [items, setItems] = useState<Wish[] | null>(null)
  const [draft, setDraft] = useState('')
  const [edits, setEdits] = useState<Record<string, string>>({})

  const load = useCallback(async () => {
    const { data, error } = await supabase.from('his_wishes').select('*').order('position').order('created_at')
    if (error) toast(errorMessage(error), 'danger')
    setItems(data ?? [])
    setEdits({})
  }, [toast])

  useEffect(() => {
    void load()
  }, [load])

  async function add() {
    const text = draft.trim()
    if (!text) return
    const { error } = await supabase.from('his_wishes').insert({ text, position: items?.length ?? 0 })
    if (error) return toast(errorMessage(error), 'danger')
    setDraft('')
    toast('Wish added')
    void load()
  }

  async function saveOne(w: Wish) {
    const text = edits[w.id]?.trim()
    if (!text || text === w.text) return
    const { error } = await supabase.from('his_wishes').update({ text }).eq('id', w.id)
    if (error) return toast(errorMessage(error), 'danger')
    toast('Wish saved')
    void load()
  }

  async function remove(w: Wish) {
    if (!confirmDelete('this wish')) return
    const { error } = await supabase.from('his_wishes').delete().eq('id', w.id)
    if (error) return toast(errorMessage(error), 'danger')
    void load()
  }

  return (
    <section className="card">
      <div className="card-header bg-transparent">
        <h2 className="h5 mb-0"><i className="bi bi-stars text-champagne me-2" aria-hidden="true" />Your wishes for 2027</h2>
        <div className="small text-body-secondary">Already glowing in the jar when she arrives. She adds hers next to them.</div>
      </div>
      <ul className="list-group list-group-flush">
        {items?.map((w) => {
          const value = edits[w.id] ?? w.text
          const dirty = value.trim() !== w.text
          return (
            <li key={w.id} className="list-group-item bg-transparent d-flex gap-2 align-items-center">
              <input className="form-control form-control-sm" maxLength={200} value={value} aria-label="Wish"
                onChange={(e) => setEdits({ ...edits, [w.id]: e.target.value })}
                onKeyDown={(e) => e.key === 'Enter' && void saveOne(w)} />
              {dirty ? (
                <button type="button" className="btn btn-sm btn-primary" onClick={() => void saveOne(w)} aria-label="Save wish"><i className="bi bi-check-lg" /></button>
              ) : (
                <button type="button" className="btn btn-sm btn-outline-danger" onClick={() => void remove(w)} aria-label="Delete wish"><i className="bi bi-trash" /></button>
              )}
            </li>
          )
        })}
      </ul>
      {items && items.length < MAX_WISHES && (
        <div className="card-footer bg-transparent">
          <form className="input-group input-group-sm" onSubmit={(e) => { e.preventDefault(); void add() }}>
            <input className="form-control" maxLength={200} placeholder="A trip to the sea, just us" value={draft}
              onChange={(e) => setDraft(e.target.value)} aria-label="New wish" />
            <button type="submit" className="btn btn-primary" disabled={!draft.trim()}><i className="bi bi-plus-lg" /> Add</button>
          </form>
        </div>
      )}
    </section>
  )
}

function HeadlinesCard() {
  const toast = useToast()
  const [values, setValues] = useState<string[] | null>(null)
  const [busy, setBusy] = useState(false)

  useEffect(() => {
    supabase.from('month_headlines').select('*').then(({ data, error }) => {
      if (error) toast(errorMessage(error), 'danger')
      const v = Array<string>(12).fill('')
      for (const r of data ?? []) v[r.month - 1] = r.headline
      setValues(v)
    })
  }, [toast])

  async function save() {
    if (!values) return
    setBusy(true)
    const rows = values.map((headline, i) => ({ month: i + 1, headline: headline.trim() }))
    const { error } = await supabase.from('month_headlines').upsert(rows, { onConflict: 'month' })
    setBusy(false)
    if (error) toast(errorMessage(error), 'danger')
    else toast('Headlines saved')
  }

  return (
    <section className="card">
      <div className="card-header bg-transparent">
        <h2 className="h5 mb-0"><i className="bi bi-calendar-heart text-champagne me-2" aria-hidden="true" />Month headlines</h2>
        <div className="small text-body-secondary">One line per chapter of the year story.</div>
      </div>
      <div className="card-body">
        {!values ? (
          <div className="placeholder-glow"><span className="placeholder col-12" style={{ height: 200 }} /></div>
        ) : (
          <div className="row g-2">
            {MONTHS.map((m, i) => (
              <div key={m} className="col-12 col-sm-6 col-xl-12">
                <div className="input-group input-group-sm">
                  <span className="input-group-text" style={{ width: '3.6rem' }}>{m.slice(0, 3)}</span>
                  <input className="form-control" maxLength={80} value={values[i]} aria-label={`${m} headline`}
                    onChange={(e) => setValues(values.map((v, vi) => (vi === i ? e.target.value : v)))} />
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
      <div className="card-footer bg-transparent text-end">
        <button type="button" className="btn btn-primary btn-sm" onClick={() => void save()} disabled={busy || !values}>
          {busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}Save headlines
        </button>
      </div>
    </section>
  )
}
