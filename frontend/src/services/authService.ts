import { httpClient } from './httpClient'
import type { LoginCredentials, LoginResponse } from '../types/auth'

export const authService = {
  async login(credentials: LoginCredentials): Promise<LoginResponse> {
    const { data } = await httpClient.post<LoginResponse>('/api/v1/auth/login', {
      auth: {
        email: credentials.email.trim().toLowerCase(),
        password: credentials.password,
      },
    })
    return data
  },
}
