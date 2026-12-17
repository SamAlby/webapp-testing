export const FINISHES = [
  { id: 'alabaster', label: 'Alabaster', color: '#e9dfcf', accent: '#c3a77e' },
  { id: 'forest', label: 'Forest', color: '#718574', accent: '#d5bf8b' },
  { id: 'cobalt', label: 'Cobalt', color: '#456caa', accent: '#d4b06b' },
] as const

export type FinishId = (typeof FINISHES)[number]['id']

export function isFinishId(value: unknown): value is FinishId {
  return typeof value === 'string' && FINISHES.some((finish) => finish.id === value)
}

export function getFinish(id: FinishId) {
  return FINISHES.find((finish) => finish.id === id) ?? FINISHES[0]
}
