import { httpClient } from './httpClient'
import type { Benefit, EmployeeBenefitsResponse } from '../types/benefit'

export interface BenefitInput {
  employee_id: number
  name: string
  value: number
}

export const benefitsService = {
  async getEmployeeBenefits(employeeId: number | string): Promise<EmployeeBenefitsResponse> {
    const { data } = await httpClient.get<EmployeeBenefitsResponse>(
      `/api/v1/employees/${employeeId}/benefits`,
    )
    return data
  },

  async create(payload: BenefitInput): Promise<Benefit> {
    const { data } = await httpClient.post<Benefit>('/api/v1/benefits', {
      benefit: payload,
    })
    return data
  },

  async update(id: number, payload: BenefitInput): Promise<Benefit> {
    const { data } = await httpClient.patch<Benefit>(`/api/v1/benefits/${id}`, {
      benefit: payload,
    })
    return data
  },

  async remove(id: number): Promise<void> {
    await httpClient.delete(`/api/v1/benefits/${id}`)
  },
}
