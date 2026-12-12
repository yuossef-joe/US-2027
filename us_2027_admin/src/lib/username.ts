/**
 * Supabase Auth works with emails, so each username maps to an address on a
 * reserved domain that never receives mail. Must match the studio-owner function.
 */
const DOMAIN = 'studio.example.com'
export const USERNAME = /^[a-z0-9][a-z0-9._-]{2,31}$/
export const toEmail = (username: string) => `${username.trim().toLowerCase()}@${DOMAIN}`
export const usernameOf = (email?: string) => email?.replace(`@${DOMAIN}`, '') ?? ''
