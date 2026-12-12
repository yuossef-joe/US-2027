import { useEffect, useId, type ReactNode } from 'react'

type Props = {
  title: string
  onClose: () => void
  children: ReactNode
  footer?: ReactNode
}

/** A bottom sheet on phones, a centred dialog from md up. */
export function Modal({ title, onClose, children, footer }: Props) {
  const titleId = useId()

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && onClose()
    document.addEventListener('keydown', onKey)
    const prev = document.body.style.overflow
    document.body.style.overflow = 'hidden'
    return () => {
      document.removeEventListener('keydown', onKey)
      document.body.style.overflow = prev
    }
  }, [onClose])

  return (
    <div className="gift-modal-backdrop" onMouseDown={(e) => e.target === e.currentTarget && onClose()}>
      <div className="gift-modal shadow-lg" role="dialog" aria-modal="true" aria-labelledby={titleId}>
        <div className="gift-modal-head d-flex align-items-center justify-content-between">
          <h2 id={titleId} className="h5 mb-0">{title}</h2>
          <button type="button" className="btn-close" aria-label="Close" onClick={onClose} />
        </div>
        <div className="gift-modal-body">{children}</div>
        {footer && <div className="gift-modal-foot d-flex gap-2 justify-content-end flex-wrap">{footer}</div>}
      </div>
    </div>
  )
}
