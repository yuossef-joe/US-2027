import { HashRouter, Navigate, Route, Routes } from 'react-router-dom'
import { Layout } from './components/Layout'
import { AuthProvider, useAuth } from './lib/auth'
import { ToastProvider } from './lib/toast'
import { Login, NoAccess } from './pages/Login'
import { Overview } from './pages/Overview'
import { Photos } from './pages/Photos'
import { Quiz } from './pages/Quiz'
import { SettingsPage } from './pages/Settings'
import { Words } from './pages/Words'

function Gate() {
  const { loading, session, isAdmin } = useAuth()
  if (loading) {
    return (
      <div className="auth-wrap">
        <div className="spinner-border text-primary" role="status"><span className="visually-hidden">Loading…</span></div>
      </div>
    )
  }
  if (!session) return <Login />
  if (!isAdmin) return <NoAccess />
  return (
    <Routes>
      <Route element={<Layout />}>
        <Route index element={<Overview />} />
        <Route path="photos" element={<Photos />} />
        <Route path="quiz" element={<Quiz />} />
        <Route path="words" element={<Words />} />
        <Route path="settings" element={<SettingsPage />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Route>
    </Routes>
  )
}

export default function App() {
  // Hash routing: works on any static host without rewrite rules.
  return (
    <HashRouter>
      <AuthProvider>
        <ToastProvider>
          <Gate />
        </ToastProvider>
      </AuthProvider>
    </HashRouter>
  )
}
