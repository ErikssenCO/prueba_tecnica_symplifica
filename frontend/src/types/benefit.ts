export interface Benefit {
  id: number
  employee_id: number
  name: string
  value: number | string
  discarded: boolean
  discarded_at: string | null
  created_at: string
  updated_at: string
}

export interface EmployeeLocation {
  lat: string
  lon: string
  display_name: string
}

export interface EmployeeSummary {
  id: number
  nombre: string
  cargo: string
  ciudad: string
  location: EmployeeLocation | null
}

export interface EmployeeBenefitsResponse {
  employee: EmployeeSummary
  benefits: Benefit[]
}
