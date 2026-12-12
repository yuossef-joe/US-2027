import type { ReactNode } from 'react'
import { NavLink, Outlet } from 'react-router-dom'
import { useAuth } from '../lib/auth'
import { usernameOf } from '../lib/username'

const NAV = [
  { to: '/', label: 'Overview', icon: 'bi-stars', end: true },
  { to: '/photos', label: 'Photos', icon: 'bi-images' },
  { to: '/quiz', label: 'Quiz', icon: 'bi-patch-question' },
  { to: '/words', label: 'Words', icon: 'bi-envelope-heart' },
  { to: '/settings', label: 'Settings', icon: 'bi-sliders' },
]

function Brand() {
  return (
    <div className="d-flex align-items-center gap-2">
      <span className="brand-mark"><i className="bi bi-heart-fill" aria-hidden="true" /></span>
      <div className="lh-sm">
        <div className="font-serif fs-5">Us, 2027</div>
        <div className="small text-body-secondary">Studio</div>
      </div>
    </div>
  )
}

export function Layout() {
  const { session, signOut } = useAuth()

  return (
    <>
      {/* Desktop sidebar */}
      <aside className="gift-sidebar d-none d-lg-flex" aria-label="Main">
        <div className="mb-4 px-2"><Brand /></div>
        <nav className="nav flex-column gap-1">
          {NAV.map((n) => (
            <NavLink key={n.to} to={n.to} end={n.end} className="nav-link">
              <i className={`bi ${n.icon}`} aria-hidden="true" /> {n.label}
            </NavLink>
          ))}
        </nav>
        <div className="mt-auto px-2 small">
          <div className="text-body-secondary text-truncate mb-2">
            <i className="bi bi-person-circle me-1" aria-hidden="true" />{usernameOf(session?.user.email)}
          </div>
          <button type="button" className="btn btn-sm btn-outline-secondary w-100" onClick={() => void signOut()}>
            <i className="bi bi-box-arrow-right me-1" aria-hidden="true" /> Sign out
          </button>
        </div>
      </aside>

      {/* Mobile top bar */}
      <header className="gift-topbar d-flex d-lg-none align-items-center justify-content-between px-3 py-2">
        <Brand />
        <button type="button" className="btn btn-sm btn-outline-secondary" onClick={() => void signOut()} aria-label="Sign out">
          <i className="bi bi-box-arrow-right" aria-hidden="true" />
        </button>
      </header>

      <main className="gift-main">
        <div className="container-xxl px-0">
          <Outlet />
        </div>
      </main>

      {/* Mobile bottom navigation */}
      <nav className="gift-bottomnav d-lg-none" aria-label="Main">
        {NAV.map((n) => (
          <NavLink key={n.to} to={n.to} end={n.end}>
            <i className={`bi ${n.icon}`} aria-hidden="true" />
            <span>{n.label}</span>
          </NavLink>
        ))}
      </nav>
    </>
  )
}

export function PageHead({ title, sub, action }: { title: string; sub?: string; action?: ReactNode }) {
  return (
    <div className="page-head d-flex align-items-end justify-content-between gap-3 flex-wrap">
      <div>
        <h1>{title}</h1>
        {sub && <p>{sub}</p>}
      </div>
      {action}
    </div>
  )
}
