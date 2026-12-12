import { createContext, useCallback, useContext, useState, type ReactNode } from 'react'

type Tone = 'success' | 'danger' | 'info'
type Toast = { id: number; text: string; tone: Tone }
type ToastFn = (text: string, tone?: Tone) => void

const ToastContext = createContext<ToastFn>(() => {})
let nextId = 1

export function ToastProvider({ children }: { children: ReactNode }) {
  const [toasts, setToasts] = useState<Toast[]>([])

  const show = useCallback<ToastFn>((text, tone = 'success') => {
    const id = nextId++
    setToasts((t) => [...t, { id, text, tone }])
    setTimeout(() => setToasts((t) => t.filter((x) => x.id !== id)), tone === 'danger' ? 6000 : 3000)
  }, [])

  const icon = { success: 'bi-check-circle-fill', danger: 'bi-exclamation-triangle-fill', info: 'bi-info-circle-fill' }

  return (
    <ToastContext.Provider value={show}>
      {children}
      <div className="toast-stack d-grid gap-2" aria-live="polite" aria-atomic="true">
        {toasts.map((t) => (
          <div key={t.id} className={`alert alert-${t.tone} d-flex align-items-center gap-2 mb-0 shadow`} role="status">
            <i className={`bi ${icon[t.tone]}`} aria-hidden="true" />
            <span>{t.text}</span>
          </div>
        ))}
      </div>
    </ToastContext.Provider>
  )
}

// eslint-disable-next-line react-refresh/only-export-components
export function useToast() {
  return useContext(ToastContext)
}
