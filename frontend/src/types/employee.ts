export interface Employee {
  id: number
  nombre: string
  cargo: string
  salario: number
  ciudad: string
  createdAt: string
  updatedAt: string
}

export interface EmployeeInput {
  nombre: string
  cargo: string
  salario: number
  ciudad: string
}
