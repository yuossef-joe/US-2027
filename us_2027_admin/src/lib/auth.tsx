import type { Session } from '@supabase/supabase-js'
import { createContext, useCallback, useContext, useEffect, useState, type ReactNode } from 'react'
import { supabase } from './supabase'

type AuthState = {
  loading: boolean
  session: Session | null
  /** True when this account is in gift_admins (RLS only lets owners see their own row). */
  isAdmin: boolean
  /** Re-checks gift_admins, e.g. right after the owner account is created. */
  refreshAdmin: () => Promise<void>
  signOut: () => Promise<void>
}

const AuthContext = createContext<AuthState | null>(null)

export function AuthProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(null)
  const [isAdmin, setIsAdmin] = useState(false)
  const [loading, setLoading] = useState(true)

  const checkAdmin = useCallback(async (s: Session | null) => {
    if (!s) {
      setIsAdmin(false)
      return
    }
    const { data } = await supabase.from('gift_admins').select('user_id').eq('user_id', s.user.id).maybeSingle()
    setIsAdmin(Boolean(data))
  }, [])

  useEffect(() => {
    let alive = true
    supabase.auth.getSession().then(async ({ data }) => {
      if (!alive) return
      setSession(data.session)
      await checkAdmin(data.session)
      if (alive) setLoading(false)
    })
    const { data: sub } = supabase.auth.onAuthStateChange((event, s) => {
      setSession(s)
      // Don't await Supabase calls inside this callback; schedule them instead.
      if (event === 'SIGNED_IN' || event === 'SIGNED_OUT' || event === 'USER_UPDATED') {
        setTimeout(() => void checkAdmin(s).finally(() => setLoading(false)), 0)
      }
    })
    return () => {
      alive = false
      sub.subscription.unsubscribe()
    }
  }, [checkAdmin])

  const value: AuthState = {
    loading,
    session,
    isAdmin,
    refreshAdmin: () => checkAdmin(session),
    signOut: async () => {
      await supabase.auth.signOut()
    },
  }
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}

// eslint-disable-next-line react-refresh/only-export-components
export function useAuth() {
  const ctx = useContext(AuthContext)
  if (!ctx) throw new Error('useAuth outside AuthProvider')
  return ctx
}
