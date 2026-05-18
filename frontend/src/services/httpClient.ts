import axios from 'axios'
import { getAuthToken, useAuth } from '../composables/useAuth'
import { router } from '../router'

export const httpClient = axios.create({
  baseURL: '/',
  timeout: 10_000,
  headers: { 'Content-Type': 'application/json' },
})

httpClient.interceptors.request.use((config) => {
  const token = getAuthToken()
  if (token) {
    config.headers.set('Authorization', `Bearer ${token}`)
  }
  return config
})

httpClient.interceptors.response.use(
  (response) => response,
  (error) => {
    const status = error?.response?.status
    const url: string = error?.config?.url ?? ''
    // No limpiamos la sesión si el 401 viene del propio login,
    // es la respuesta esperada cuando las credenciales son inválidas.
    if (status === 401 && !url.includes('/api/v1/auth/login')) {
      useAuth().clearSession()
      const current = router.currentRoute.value
      if (current.name !== 'login') {
        router.replace({ name: 'login', query: { redirect: current.fullPath } })
      }
    }
    return Promise.reject(error)
  },
)
