import { useEffect, useState, type FormEvent } from 'react'
import { useAuth } from '../lib/auth'
import { errorMessage, supabase } from '../lib/supabase'
import { USERNAME, toEmail, usernameOf } from '../lib/username'


export function Login() {
  const [hasOwner, setHasOwner] = useState<boolean | null>(null)
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
  const [confirm, setConfirm] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    supabase.functions
      .invoke<{ hasOwner: boolean }>('studio-owner', { body: { action: 'status' } })
      .then(({ data }) => setHasOwner(data?.hasOwner ?? true))
  }, [])

  const creating = hasOwner === false
  const name = username.trim().toLowerCase()
  const valid = creating
    ? USERNAME.test(name) && password.length >= 8 && password === confirm
    : name.length > 0 && password.length > 0

  async function submit(e: FormEvent) {
    e.preventDefault()
    if (!valid) return
    setBusy(true)
    setError(null)
    try {
      if (creating) {
        const { data, error } = await supabase.functions.invoke<{ ok?: boolean; error?: string }>('studio-owner', {
          body: { action: 'create', username: name, password },
        })
        if (error) {
          // Non-2xx: the function's own message is in the response body.
          const body = await (error as { context?: Response }).context?.json?.().catch(() => null)
          throw new Error(body?.error ?? error.message)
        }
        if (!data?.ok) throw new Error(data?.error ?? 'Could not create the account.')
      }
      const { error } = await supabase.auth.signInWithPassword({ email: toEmail(name), password })
      if (error) throw new Error(error.message === 'Invalid login credentials' ? 'Wrong username or password.' : error.message)
    } catch (err) {
      setError(errorMessage(err))
      setBusy(false)
    }
  }

  return (
    <div className="auth-wrap">
      <div className="card shadow-lg w-100" style={{ maxWidth: 420 }}>
        <div className="card-body p-4 p-sm-5">
          <div className="text-center mb-4">
            <span className="brand-mark mb-3" style={{ width: '3rem', height: '3rem', fontSize: '1.4rem' }}>
              <i className="bi bi-heart-fill" aria-hidden="true" />
            </span>
            <h1 className="h3 mb-1">Us, 2027 <span className="fst-italic text-champagne">Studio</span></h1>
            <p className="text-body-secondary small mb-0">
              {creating ? 'First visit: choose the admin username and password.' : 'Where the gift gets made: photos, quiz and words.'}
            </p>
          </div>

          {hasOwner === null ? (
            <div className="text-center py-4"><div className="spinner-border text-primary" role="status" /></div>
          ) : (
            <form onSubmit={submit} noValidate>
              <div className="form-floating mb-3">
                <input id="username" className="form-control" placeholder="username" autoComplete="username"
                  autoCapitalize="none" autoCorrect="off" spellCheck={false} maxLength={32} required
                  value={username} onChange={(e) => setUsername(e.target.value)} />
                <label htmlFor="username">Username</label>
                {creating && username && !USERNAME.test(name) && (
                  <div className="form-text text-rose">3–32 characters: letters, numbers, dot, dash or underscore.</div>
                )}
              </div>
              <div className="form-floating mb-3">
                <input id="password" type="password" className="form-control" placeholder="Password" maxLength={72}
                  autoComplete={creating ? 'new-password' : 'current-password'} required
                  value={password} onChange={(e) => setPassword(e.target.value)} />
                <label htmlFor="password">Password{creating && ' (8+ characters)'}</label>
              </div>
              {creating && (
                <div className="form-floating mb-3">
                  <input id="confirm" type="password" className="form-control" placeholder="Repeat password" maxLength={72}
                    autoComplete="new-password" required value={confirm} onChange={(e) => setConfirm(e.target.value)} />
                  <label htmlFor="confirm">Repeat password</label>
                  {confirm && confirm !== password && <div className="form-text text-rose">Passwords don't match.</div>}
                </div>
              )}
              {error && <div className="alert alert-danger small py-2" role="alert">{error}</div>}
              <button type="submit" className="btn btn-primary btn-lg w-100" disabled={busy || !valid}>
                {busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}
                {creating ? 'Create admin & sign in' : 'Sign in'}
              </button>
              {creating && (
                <p className="small text-body-secondary mt-3 mb-0">
                  This is the only account that can ever be created here. Keep the password somewhere safe: there's no reset email.
                </p>
              )}
            </form>
          )}
        </div>
      </div>
    </div>
  )
}

export function NoAccess() {
  const { session, signOut } = useAuth()
  return (
    <div className="auth-wrap">
      <div className="card w-100 text-center" style={{ maxWidth: 420 }}>
        <div className="card-body p-5">
          <i className="bi bi-lock text-champagne display-5" aria-hidden="true" />
          <h1 className="h4 mt-3">This studio is taken</h1>
          <p className="text-body-secondary small">
            {usernameOf(session?.user.email)} is signed in, but only the admin can edit the gift.
          </p>
          <button type="button" className="btn btn-outline-secondary" onClick={() => void signOut()}>Sign out</button>
        </div>
      </div>
    </div>
  )
}
