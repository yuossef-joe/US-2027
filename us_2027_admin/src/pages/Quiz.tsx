import { useCallback, useEffect, useState } from 'react'
import { PageHead } from '../components/Layout'
import { Modal } from '../components/Modal'
import type { Memory, QuizQuestion } from '../lib/database.types'
import { confirmDelete, formatDate, useSignedUrls } from '../lib/hooks'
import { errorMessage, supabase } from '../lib/supabase'
import { useToast } from '../lib/toast'

type Draft = Pick<QuizQuestion, 'question' | 'options' | 'answer' | 'reward_memory_id'> & { id?: string }
const LETTERS = ['A', 'B', 'C', 'D']

export function Quiz() {
  const toast = useToast()
  const [items, setItems] = useState<QuizQuestion[] | null>(null)
  const [memories, setMemories] = useState<Memory[]>([])
  const [editing, setEditing] = useState<Draft | null>(null)

  const load = useCallback(async () => {
    const [q, m] = await Promise.all([
      supabase.from('quiz_questions').select('*').order('position').order('created_at'),
      supabase.from('memories').select('*').order('taken_on'),
    ])
    if (q.error || m.error) toast(errorMessage(q.error ?? m.error), 'danger')
    setItems(q.data ?? [])
    setMemories(m.data ?? [])
  }, [toast])

  useEffect(() => {
    void load()
  }, [load])

  const byId = new Map(memories.map((m) => [m.id, m]))
  const urls = useSignedUrls(memories.map((m) => m.photo_path))

  async function move(index: number, dir: -1 | 1) {
    if (!items) return
    const a = items[index]
    const b = items[index + dir]
    if (!b) return
    const next = [...items]
    next[index] = b
    next[index + dir] = a
    setItems(next)
    // Rewrite positions as 0..n so they stay tidy whatever they were before.
    const results = await Promise.all(
      next.map((q, i) => (q.position === i ? null : supabase.from('quiz_questions').update({ position: i }).eq('id', q.id))),
    )
    const failed = results.find((r) => r?.error)
    if (failed?.error) toast(errorMessage(failed.error), 'danger')
    void load()
  }

  async function remove(q: QuizQuestion) {
    if (!confirmDelete('this question')) return
    const { error } = await supabase.from('quiz_questions').delete().eq('id', q.id)
    if (error) toast(errorMessage(error), 'danger')
    else toast('Question deleted', 'info')
    void load()
  }

  return (
    <>
      <PageHead
        title="Quiz"
        sub="“How well do you know us?” Each right answer reveals its reward photo."
        action={
          <button type="button" className="btn btn-primary"
            onClick={() => setEditing({ question: '', options: ['', ''], answer: 0, reward_memory_id: null })}>
            <i className="bi bi-plus-lg me-1" aria-hidden="true" />Question
          </button>
        }
      />

      {!items && <div className="text-center py-5"><div className="spinner-border text-primary" role="status" /></div>}
      {items?.length === 0 && <p className="text-body-secondary text-center py-5">No questions yet.</p>}

      <div className="d-grid gap-3">
        {items?.map((q, i) => {
          const reward = q.reward_memory_id ? byId.get(q.reward_memory_id) : undefined
          return (
            <article key={q.id} className="card">
              <div className="card-body d-flex gap-3">
                <div className="d-flex flex-column align-items-center gap-1">
                  <span className="font-serif fs-4 text-champagne lh-1">{i + 1}</span>
                  <button type="button" className="btn btn-sm btn-link text-body-secondary p-0" disabled={i === 0}
                    onClick={() => void move(i, -1)} aria-label="Move up"><i className="bi bi-chevron-up" /></button>
                  <button type="button" className="btn btn-sm btn-link text-body-secondary p-0" disabled={i === items.length - 1}
                    onClick={() => void move(i, 1)} aria-label="Move down"><i className="bi bi-chevron-down" /></button>
                </div>
                <div className="flex-grow-1 min-w-0">
                  <h2 className="h6 font-serif fs-5 mb-2">{q.question}</h2>
                  <ul className="list-unstyled small mb-2 d-grid gap-1">
                    {q.options.map((o, oi) => (
                      <li key={oi} className={oi === q.answer ? 'text-champagne fw-semibold' : 'text-body-secondary'}>
                        <i className={`bi me-1 ${oi === q.answer ? 'bi-check-circle-fill' : 'bi-circle'}`} aria-hidden="true" />
                        {o}{oi === q.answer && <span className="visually-hidden"> (correct)</span>}
                      </li>
                    ))}
                  </ul>
                  <div className="small text-body-secondary">
                    <i className="bi bi-gift me-1" aria-hidden="true" />
                    {reward ? `Reward: ${reward.title || formatDate(reward.taken_on)}` : 'No reward photo'}
                  </div>
                </div>
                {reward && urls[reward.photo_path] && (
                  <img src={urls[reward.photo_path]} alt="" className="rounded-3 d-none d-sm-block" style={{ width: 72, height: 90, objectFit: 'cover' }} />
                )}
                <div className="d-flex flex-column gap-2">
                  <button type="button" className="btn btn-sm btn-outline-secondary" aria-label="Edit"
                    onClick={() => setEditing({ id: q.id, question: q.question, options: [...q.options], answer: q.answer, reward_memory_id: q.reward_memory_id })}>
                    <i className="bi bi-pencil" />
                  </button>
                  <button type="button" className="btn btn-sm btn-outline-danger" aria-label="Delete" onClick={() => void remove(q)}>
                    <i className="bi bi-trash" />
                  </button>
                </div>
              </div>
            </article>
          )
        })}
      </div>

      {editing && (
        <EditQuestion
          draft={editing}
          memories={memories}
          urls={urls}
          nextPosition={items?.length ?? 0}
          onClose={() => setEditing(null)}
          onSaved={() => {
            setEditing(null)
            void load()
          }}
        />
      )}
    </>
  )
}

function EditQuestion({ draft, memories, urls, nextPosition, onClose, onSaved }: {
  draft: Draft
  memories: Memory[]
  urls: Record<string, string>
  nextPosition: number
  onClose: () => void
  onSaved: () => void
}) {
  const toast = useToast()
  const [d, setD] = useState(draft)
  const [busy, setBusy] = useState(false)

  const options = d.options.map((o) => o.trim())
  const valid = d.question.trim().length > 0 && options.length >= 2 && options.every(Boolean) && d.answer < options.length

  function setOption(i: number, v: string) {
    setD((x) => ({ ...x, options: x.options.map((o, oi) => (oi === i ? v : o)) }))
  }
  function removeOption(i: number) {
    setD((x) => ({
      ...x,
      options: x.options.filter((_, oi) => oi !== i),
      answer: x.answer === i ? 0 : x.answer > i ? x.answer - 1 : x.answer,
    }))
  }

  async function save() {
    setBusy(true)
    const row = { question: d.question.trim(), options, answer: d.answer, reward_memory_id: d.reward_memory_id }
    const { error } = d.id
      ? await supabase.from('quiz_questions').update(row).eq('id', d.id)
      : await supabase.from('quiz_questions').insert({ ...row, position: nextPosition })
    if (error) {
      toast(errorMessage(error), 'danger')
      setBusy(false)
      return
    }
    toast(d.id ? 'Question saved' : 'Question added')
    onSaved()
  }

  return (
    <Modal
      title={d.id ? 'Edit question' : 'New question'}
      onClose={onClose}
      footer={
        <>
          <button type="button" className="btn btn-outline-secondary" onClick={onClose} disabled={busy}>Cancel</button>
          <button type="button" className="btn btn-primary" onClick={() => void save()} disabled={busy || !valid}>
            {busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}Save
          </button>
        </>
      }
    >
      <div className="mb-3">
        <label className="form-label" htmlFor="q-text">Question</label>
        <input id="q-text" className="form-control" maxLength={140} placeholder="Where was our very first date?"
          value={d.question} onChange={(e) => setD({ ...d, question: e.target.value })} />
      </div>

      <fieldset className="mb-3">
        <legend className="form-label fs-6">Answers <span className="small text-body-secondary">: pick the correct one</span></legend>
        <div className="d-grid gap-2">
          {d.options.map((o, i) => (
            <div key={i} className="option-row input-group">
              <label className="input-group-text gap-2" title="Correct answer">
                <input className="form-check-input" type="radio" name="answer" checked={d.answer === i}
                  onChange={() => setD({ ...d, answer: i })} aria-label={`Option ${LETTERS[i]} is correct`} />
                <span className="fw-semibold">{LETTERS[i]}</span>
              </label>
              <input className={`form-control ${d.answer === i ? 'border-primary' : ''}`} maxLength={60} value={o}
                onChange={(e) => setOption(i, e.target.value)} aria-label={`Option ${LETTERS[i]}`} />
              {d.options.length > 2 && (
                <button type="button" className="btn btn-outline-secondary" onClick={() => removeOption(i)} aria-label={`Remove option ${LETTERS[i]}`}>
                  <i className="bi bi-x-lg" />
                </button>
              )}
            </div>
          ))}
        </div>
        {d.options.length < 4 && (
          <button type="button" className="btn btn-sm btn-link px-0 mt-1" onClick={() => setD({ ...d, options: [...d.options, ''] })}>
            <i className="bi bi-plus" aria-hidden="true" /> Add option
          </button>
        )}
      </fieldset>

      <div>
        <div className="form-label">Reward photo</div>
        <div className="d-flex gap-2 overflow-auto pb-2">
          <button type="button" className={`reward-pick d-grid place-items-center text-body-secondary ${d.reward_memory_id ? '' : 'selected'}`}
            onClick={() => setD({ ...d, reward_memory_id: null })} aria-pressed={!d.reward_memory_id}>
            <span className="small m-auto">None</span>
          </button>
          {memories.map((m) => (
            <button key={m.id} type="button" className={`reward-pick ${d.reward_memory_id === m.id ? 'selected' : ''}`}
              onClick={() => setD({ ...d, reward_memory_id: m.id })} aria-pressed={d.reward_memory_id === m.id}
              aria-label={m.title || formatDate(m.taken_on)} title={m.title || formatDate(m.taken_on)}>
              {urls[m.photo_path] && <img src={urls[m.photo_path]} alt="" loading="lazy" />}
            </button>
          ))}
        </div>
        {memories.length === 0 && <div className="small text-body-secondary">Upload photos first to pick a reward.</div>}
      </div>
    </Modal>
  )
}
