import { computed, ref } from 'vue'
import type { AuthUser } from '../types/auth'

const TOKEN_KEY = 'symplifica.auth.token'
const USER_KEY = 'symplifica.auth.user'

function readStoredUser(): AuthUser | null {
  const raw = localStorage.getItem(USER_KEY)
  if (!raw) return null
  try {
    return JSON.parse(raw) as AuthUser
  } catch {
    return null
  }
}

// Decodifica el payload de un JWT sin verificar firma — el secreto vive en el
// servidor. Sirve solo para leer `exp` y evitar enviar tokens ya vencidos.
function decodeJwtPayload(token: string): Record<string, unknown> | null {
  const parts = token.split('.')
  if (parts.length !== 3) return null
  try {
    const base64 = parts[1].replace(/-/g, '+').replace(/_/g, '/')
    const padded = base64 + '='.repeat((4 - (base64.length % 4)) % 4)
    return JSON.parse(atob(padded))
  } catch {
    return null
  }
}

export function isJwtExpired(token: string): boolean {
  const payload = decodeJwtPayload(token)
  const exp = payload?.exp
  if (typeof exp !== 'number') return true
  return Date.now() >= exp * 1000
}

const token = ref<string | null>(localStorage.getItem(TOKEN_KEY))
const user = ref<AuthUser | null>(readStoredUser())

export function useAuth() {
  function setSession(nextToken: string, nextUser: AuthUser) {
    token.value = nextToken
    user.value = nextUser
    localStorage.setItem(TOKEN_KEY, nextToken)
    localStorage.setItem(USER_KEY, JSON.stringify(nextUser))
  }

  function clearSession() {
    token.value = null
    user.value = null
    localStorage.removeItem(TOKEN_KEY)
    localStorage.removeItem(USER_KEY)
  }

  return {
    token: computed(() => token.value),
    user: computed(() => user.value),
    isAuthenticated: computed(
      () => Boolean(token.value) && !isJwtExpired(token.value as string),
    ),
    setSession,
    clearSession,
  }
}

export function getAuthToken(): string | null {
  return token.value
}
