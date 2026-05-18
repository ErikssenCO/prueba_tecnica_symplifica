// 32 capitales de departamento de Colombia (orden alfabético).
// Útil para inputs tipo dropdown que requieran normalizar el valor
// y evitar errores de tipificación.
export const COLOMBIAN_CITIES = [
  'Armenia',
  'Arauca',
  'Barranquilla',
  'Bogotá',
  'Bucaramanga',
  'Cali',
  'Cartagena',
  'Cúcuta',
  'Florencia',
  'Ibagué',
  'Inírida',
  'Leticia',
  'Manizales',
  'Medellín',
  'Mitú',
  'Mocoa',
  'Montería',
  'Neiva',
  'Pasto',
  'Pereira',
  'Popayán',
  'Puerto Carreño',
  'Quibdó',
  'Riohacha',
  'San Andrés',
  'San José del Guaviare',
  'Santa Marta',
  'Sincelejo',
  'Tunja',
  'Valledupar',
  'Villavicencio',
  'Yopal',
] as const

export type ColombianCity = (typeof COLOMBIAN_CITIES)[number]
