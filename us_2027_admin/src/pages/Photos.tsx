import { useCallback, useEffect, useMemo, useRef, useState, type ChangeEvent, type DragEvent } from 'react'
import { PageHead } from '../components/Layout'
import { Modal } from '../components/Modal'
import type { Memory } from '../lib/database.types'
import { MONTHS, confirmDelete, formatDate, useSignedUrls } from '../lib/hooks'
import { photoDate, toWebp } from '../lib/images'
import { BUCKET, errorMessage, forgetSignedUrl, supabase } from '../lib/supabase'
import { useToast } from '../lib/toast'

type Filter = 'all' | 'hero' | 'untitled'

async function uploadPhoto(file: File): Promise<string> {
  const blob = await toWebp(file)
  const path = `photos/${crypto.randomUUID()}.webp`
  const { error } = await supabase.storage.from(BUCKET).upload(path, blob, { contentType: 'image/webp', upsert: false })
  if (error) throw error
  return path
}

export function Photos() {
  const toast = useToast()
  const [items, setItems] = useState<Memory[] | null>(null)
  const [filter, setFilter] = useState<Filter>('all')
  const [editing, setEditing] = useState<Memory | null>(null)
  const [progress, setProgress] = useState<{ done: number; total: number } | null>(null)
  const [over, setOver] = useState(false)
  const inputRef = useRef<HTMLInputElement>(null)

  const load = useCallback(async () => {
    const { data, error } = await supabase.from('memories').select('*').order('taken_on').order('created_at')
    if (error) toast(errorMessage(error), 'danger')
    else setItems(data)
  }, [toast])

  useEffect(() => {
    void load()
  }, [load])

  const urls = useSignedUrls(items?.map((m) => m.photo_path) ?? [])

  async function addFiles(files: File[]) {
    const images = files.filter((f) => f.type.startsWith('image/'))
    if (!images.length) return
    setProgress({ done: 0, total: images.length })
    let ok = 0
    for (const file of images) {
      try {
        const [path, taken_on] = await Promise.all([uploadPhoto(file), photoDate(file)])
        const { error } = await supabase.from('memories').insert({ photo_path: path, taken_on })
        if (error) {
          await supabase.storage.from(BUCKET).remove([path])
          throw error
        }
        ok++
      } catch (e) {
        toast(`${file.name}: ${errorMessage(e)}`, 'danger')
      }
      setProgress((p) => p && { ...p, done: p.done + 1 })
    }
    setProgress(null)
    if (ok) toast(`${ok} photo${ok > 1 ? 's' : ''} added. Give them titles when you have a moment.`)
    void load()
  }

  function onPick(e: ChangeEvent<HTMLInputElement>) {
    void addFiles(Array.from(e.target.files ?? []))
    e.target.value = ''
  }

  function onDrop(e: DragEvent) {
    e.preventDefault()
    setOver(false)
    void addFiles(Array.from(e.dataTransfer.files))
  }

  const groups = useMemo(() => {
    const visible = (items ?? []).filter((m) =>
      filter === 'hero' ? m.hero : filter === 'untitled' ? !m.title.trim() : true,
    )
    const map = new Map<string, Memory[]>()
    for (const m of visible) {
      const k = m.taken_on.slice(0, 7)
      map.set(k, [...(map.get(k) ?? []), m])
    }
    return [...map.entries()]
  }, [items, filter])

  const heroCount = items?.filter((m) => m.hero).length ?? 0
  const untitled = items?.filter((m) => !m.title.trim()).length ?? 0

  return (
    <>
      <PageHead
        title="Photos"
        sub={items ? `${items.length} memories · ${heroCount} heroes (they star in the sky and the fireworks)` : 'Loading…'}
      />

      <div
        className={`dropzone mb-4 ${over ? 'over' : ''}`}
        role="button"
        tabIndex={0}
        onClick={() => !progress && inputRef.current?.click()}
        onKeyDown={(e) => (e.key === 'Enter' || e.key === ' ') && inputRef.current?.click()}
        onDragOver={(e) => {
          e.preventDefault()
          setOver(true)
        }}
        onDragLeave={() => setOver(false)}
        onDrop={onDrop}
      >
        <input ref={inputRef} type="file" accept="image/*" multiple hidden onChange={onPick} />
        {progress ? (
          <div className="mx-auto" style={{ maxWidth: 360 }}>
            <div className="mb-2 small">Uploading {Math.min(progress.done + 1, progress.total)} of {progress.total}…</div>
            <div className="progress" role="progressbar" aria-valuenow={progress.done} aria-valuemin={0} aria-valuemax={progress.total}>
              <div className="progress-bar" style={{ width: `${(progress.done / progress.total) * 100}%` }} />
            </div>
          </div>
        ) : (
          <>
            <i className="bi bi-cloud-arrow-up fs-2 text-champagne" aria-hidden="true" />
            <div className="fw-semibold mt-1">Tap to add photos <span className="d-none d-md-inline">or drop them here</span></div>
            <div className="small text-body-secondary">Resized to 1600px WebP on your device. The date is read from the photo.</div>
          </>
        )}
      </div>

      <div className="d-flex gap-2 mb-3 overflow-auto pb-1" role="group" aria-label="Filter">
        {([
          ['all', `All${items ? ` · ${items.length}` : ''}`],
          ['hero', `Heroes · ${heroCount}`],
          ['untitled', `Needs a title · ${untitled}`],
        ] as const).map(([k, label]) => (
          <button key={k} type="button" className={`btn btn-sm rounded-pill text-nowrap ${filter === k ? 'btn-primary' : 'btn-outline-secondary'}`}
            onClick={() => setFilter(k)} aria-pressed={filter === k}>
            {label}
          </button>
        ))}
      </div>

      {!items && <div className="text-center py-5"><div className="spinner-border text-primary" role="status" /></div>}
      {items && groups.length === 0 && (
        <div className="text-center text-body-secondary py-5">
          <i className="bi bi-images fs-1 d-block mb-2" aria-hidden="true" />
          {items.length ? 'Nothing matches this filter.' : 'No photos yet. Add your favourite ones above.'}
        </div>
      )}

      {groups.map(([ym, list]) => {
        const [y, m] = ym.split('-').map(Number)
        return (
          <section key={ym} className="mb-4">
            <h2 className="month-head h5 mb-3">{MONTHS[m - 1]} {y} <span className="small text-body-secondary fst-normal">· {list.length}</span></h2>
            <div className="row row-cols-2 row-cols-sm-3 row-cols-md-4 row-cols-xl-5 g-2 g-md-3">
              {list.map((mem) => (
                <div className="col" key={mem.id}>
                  <div className="photo-tile" role="button" tabIndex={0} aria-label={`Edit ${mem.title || 'untitled photo'}`}
                    onClick={() => setEditing(mem)} onKeyDown={(e) => e.key === 'Enter' && setEditing(mem)}>
                    {urls[mem.photo_path] && <img src={urls[mem.photo_path]} alt="" loading="lazy" />}
                    <div className="tile-badges">
                      {mem.hero && <span className="badge text-bg-primary"><i className="bi bi-star-fill" aria-label="Hero" /></span>}
                      {mem.scratch && <span className="badge text-bg-info"><i className="bi bi-magic" aria-label="Scratch card" /></span>}
                    </div>
                    <div className="tile-meta">
                      <div className={`fw-semibold text-truncate ${mem.title ? '' : 'text-rose fst-italic'}`}>{mem.title || 'Add a title'}</div>
                      <div className="text-body-secondary">{formatDate(mem.taken_on)}</div>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </section>
        )
      })}

      {editing && (
        <EditMemory
          memory={editing}
          url={urls[editing.photo_path]}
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

function EditMemory({ memory, url, onClose, onSaved }: { memory: Memory; url?: string; onClose: () => void; onSaved: () => void }) {
  const toast = useToast()
  const [form, setForm] = useState(memory)
  const [preview, setPreview] = useState(url)
  const [newFile, setNewFile] = useState<File | null>(null)
  const [busy, setBusy] = useState(false)
  const fileRef = useRef<HTMLInputElement>(null)
  const set = <K extends keyof Memory>(k: K, v: Memory[K]) => setForm((f) => ({ ...f, [k]: v }))

  useEffect(() => () => {
    if (preview?.startsWith('blob:')) URL.revokeObjectURL(preview)
  }, [preview])

  async function save() {
    setBusy(true)
    try {
      let photo_path = memory.photo_path
      if (newFile) photo_path = await uploadPhoto(newFile)
      const { error } = await supabase.from('memories').update({
        title: form.title.trim(),
        caption: form.caption.trim(),
        place: form.place.trim(),
        taken_on: form.taken_on,
        hero: form.hero,
        scratch: form.scratch,
        photo_path,
      }).eq('id', memory.id)
      if (error) throw error
      if (newFile) {
        await supabase.storage.from(BUCKET).remove([memory.photo_path])
        forgetSignedUrl(memory.photo_path)
      }
      toast('Saved')
      onSaved()
    } catch (e) {
      toast(errorMessage(e), 'danger')
      setBusy(false)
    }
  }

  async function remove() {
    if (!confirmDelete('this photo')) return
    setBusy(true)
    const { error } = await supabase.from('memories').delete().eq('id', memory.id)
    if (error) {
      toast(errorMessage(error), 'danger')
      setBusy(false)
      return
    }
    await supabase.storage.from(BUCKET).remove([memory.photo_path])
    toast('Photo deleted', 'info')
    onSaved()
  }

  return (
    <Modal
      title={memory.title || 'New memory'}
      onClose={onClose}
      footer={
        <>
          <button type="button" className="btn btn-outline-danger me-auto" onClick={() => void remove()} disabled={busy}>
            <i className="bi bi-trash" aria-hidden="true" /><span className="d-none d-sm-inline ms-1">Delete</span>
          </button>
          <button type="button" className="btn btn-outline-secondary" onClick={onClose} disabled={busy}>Cancel</button>
          <button type="button" className="btn btn-primary" onClick={() => void save()} disabled={busy || !form.taken_on}>
            {busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}Save
          </button>
        </>
      }
    >
      <div className="row g-3">
        <div className="col-12 col-md-5">
          <div className="photo-tile" style={{ cursor: 'default' }}>
            {preview && <img src={preview} alt="" />}
          </div>
          <input ref={fileRef} type="file" accept="image/*" hidden onChange={(e) => {
            const f = e.target.files?.[0]
            if (f) {
              setNewFile(f)
              setPreview(URL.createObjectURL(f))
            }
          }} />
          <button type="button" className="btn btn-sm btn-outline-secondary w-100 mt-2" onClick={() => fileRef.current?.click()}>
            <i className="bi bi-arrow-repeat me-1" aria-hidden="true" />Replace photo
          </button>
        </div>
        <div className="col-12 col-md-7">
          <div className="mb-3">
            <label className="form-label" htmlFor="m-title">Title</label>
            <input id="m-title" className="form-control" maxLength={80} placeholder="The night we got lost"
              value={form.title} onChange={(e) => set('title', e.target.value)} />
          </div>
          <div className="mb-3">
            <label className="form-label" htmlFor="m-caption">Caption</label>
            <textarea id="m-caption" className="form-control" rows={3} maxLength={400}
              placeholder="What you remember about this moment…"
              value={form.caption} onChange={(e) => set('caption', e.target.value)} />
          </div>
          <div className="row g-2 mb-3">
            <div className="col-7">
              <label className="form-label" htmlFor="m-place">Place</label>
              <input id="m-place" className="form-control" maxLength={60} value={form.place} onChange={(e) => set('place', e.target.value)} />
            </div>
            <div className="col-5">
              <label className="form-label" htmlFor="m-date">Date</label>
              <input id="m-date" type="date" className="form-control" required value={form.taken_on} onChange={(e) => set('taken_on', e.target.value)} />
            </div>
          </div>
          <div className="form-check form-switch mb-2">
            <input id="m-hero" className="form-check-input" type="checkbox" role="switch" checked={form.hero} onChange={(e) => set('hero', e.target.checked)} />
            <label className="form-check-label" htmlFor="m-hero">
              Hero <span className="text-body-secondary small">: a star in the sky and a firework at midnight</span>
            </label>
          </div>
          <div className="form-check form-switch">
            <input id="m-scratch" className="form-check-input" type="checkbox" role="switch" checked={form.scratch} onChange={(e) => set('scratch', e.target.checked)} />
            <label className="form-check-label" htmlFor="m-scratch">
              Scratch card <span className="text-body-secondary small">: she scratches gold foil to reveal it</span>
            </label>
          </div>
        </div>
      </div>
    </Modal>
  )
}
