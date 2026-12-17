import { describe, expect, it } from 'vitest'
import { getFinish, isFinishId } from './finishes'

describe('product finishes', () => {
  it('accepts a configured finish and rejects unknown values', () => {
    expect(isFinishId('forest')).toBe(true)
    expect(isFinishId('ultraviolet')).toBe(false)
    expect(isFinishId(null)).toBe(false)
  })

  it('returns the selected product finish', () => {
    expect(getFinish('cobalt').label).toBe('Cobalt')
  })
})
