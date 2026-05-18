import { httpClient } from './httpClient'
import type { Employee, EmployeeInput } from '../types/employee'

const RESOURCE = '/api/employees'

export const employeesService = {
  async list(): Promise<Employee[]> {
    const { data } = await httpClient.get<Employee[]>(RESOURCE)
    return data
  },

  // El backend no expone GET /api/employees/:id, así que filtramos de la lista.
  // Reemplazar por un GET directo si se agrega ese endpoint.
  async find(id: number | string): Promise<Employee> {
    const all = await this.list()
    const found = all.find((e) => String(e.id) === String(id))
    if (!found) throw new Error(`Empleado ${id} no encontrado`)
    return found
  },

  async create(payload: EmployeeInput): Promise<Employee> {
    const { data } = await httpClient.post<Employee>(RESOURCE, payload)
    return data
  },

  async update(id: number | string, payload: EmployeeInput): Promise<Employee> {
    const { data } = await httpClient.put<Employee>(`${RESOURCE}/${id}`, payload)
    return data
  },
}
