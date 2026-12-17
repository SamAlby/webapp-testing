'use client'

import { useEffect, useState } from 'react'
import Link from 'next/link'
import ProductViewer from './product-viewer-loader'
import { FINISHES, type FinishId } from '@/lib/finishes'

type SavedConfiguration = {
  id: string
  name: string
  finish: FinishId
}

export default function ProductWorkbench() {
  const [finish, setFinish] = useState<FinishId>('alabaster')
  const [name, setName] = useState('Sunday reading nook')
  const [saved, setSaved] = useState<SavedConfiguration[]>([])
  const [saving, setSaving] = useState(false)
  const [message, setMessage] = useState('Loading saved designs…')

  useEffect(() => {
    let active = true

    fetch('/api/configurations')
      .then(async (response) => {
        if (!response.ok) throw new Error('Could not load saved designs')
        return (await response.json()) as SavedConfiguration[]
      })
      .then((configurations) => {
        if (!active) return
        setSaved(configurations)
        setMessage(configurations.length ? 'Your recent designs' : 'Your saved designs will appear here')
      })
      .catch(() => {
        if (active) setMessage('Start the database with Docker Compose to save designs.')
      })

    return () => {
      active = false
    }
  }, [])

  async function saveConfiguration() {
    setSaving(true)
    setMessage('Saving your design…')

    try {
      const response = await fetch('/api/configurations', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name, finish }),
      })
      const result = await response.json()
      if (!response.ok) throw new Error(result.error ?? 'Could not save this design')

      setSaved((current) => [result as SavedConfiguration, ...current].slice(0, 8))
      setMessage('Design saved to your studio.')
    } catch (error) {
      setMessage(error instanceof Error ? error.message : 'Could not save this design.')
    } finally {
      setSaving(false)
    }
  }

  return (
    <main className="page-shell">
      <header className="topbar">
        <Link className="brand" href="/" aria-label="Orbit Studio home">
          <span className="brand-mark"><span /></span>
          <span>orbit<span className="brand-light">studio</span></span>
        </Link>
        <span className="topbar-note">A small study in good light</span>
        <span className="edition-pill">OBJECT 001 <span>·</span> TABLE LIGHT</span>
      </header>

      <section className="intro-grid">
        <div className="intro-copy">
          <p className="eyebrow"><span /> THE OBJECT STUDIO</p>
          <h1>Make room<br />for a little <em>glow.</em></h1>
          <p className="intro-lede">
            Meet the Halo table light. Turn it around, try a finish, and save the one that feels like yours.
          </p>
          <div className="product-meta">
            <div><span className="meta-label">DESIGNED FOR</span><strong>Slow evenings</strong></div>
            <div><span className="meta-label">MATERIAL</span><strong>Powder-coated steel</strong></div>
          </div>
        </div>

        <ProductViewer finish={finish} />
      </section>

      <section className="workbench" aria-labelledby="configure-heading">
        <div className="workbench-heading">
          <div>
            <p className="eyebrow">YOUR LITTLE CORNER OF THE STUDIO</p>
            <h2 id="configure-heading">Make it yours.</h2>
          </div>
          <span className="step-label"><span>01</span> PERSONALISE</span>
        </div>

        <div className="controls-grid">
          <div className="finish-control">
            <span className="control-label">Choose a finish</span>
            <div className="finish-options" role="group" aria-label="Lamp finish">
              {FINISHES.map((option) => (
                <button
                  className={`finish-option ${finish === option.id ? 'selected' : ''}`}
                  type="button"
                  key={option.id}
                  aria-label={`Choose ${option.label} finish`}
                  aria-pressed={finish === option.id}
                  onClick={() => setFinish(option.id)}
                >
                  <span className="finish-swatch" style={{ backgroundColor: option.color }} />
                  <span>{option.label}</span>
                </button>
              ))}
            </div>
          </div>

          <div className="save-control">
            <label className="control-label" htmlFor="configuration-name">Name your design</label>
            <div className="save-row">
              <input
                id="configuration-name"
                value={name}
                maxLength={48}
                onChange={(event) => setName(event.target.value)}
              />
              <button
                className="save-button"
                type="button"
                onClick={saveConfiguration}
                disabled={saving || !name.trim()}
              >
                {saving ? 'Saving…' : 'Save design'} <span aria-hidden="true">↗</span>
              </button>
            </div>
          </div>
        </div>

        <div className="saved-section" aria-live="polite">
          <div className="saved-heading">
            <span className="control-label">Saved in your studio</span>
            <span className="saved-count">{saved.length.toString().padStart(2, '0')}</span>
          </div>
          {saved.length > 0 ? (
            <ul className="saved-list">
              {saved.map((configuration) => {
                const savedFinish = FINISHES.find((item) => item.id === configuration.finish)
                return (
                  <li className="saved-item" key={configuration.id}>
                    <span className="saved-swatch" style={{ backgroundColor: savedFinish?.color ?? '#ddd' }} />
                    <span className="saved-name">{configuration.name}</span>
                    <span className="saved-finish">{savedFinish?.label ?? configuration.finish}</span>
                  </li>
                )
              })}
            </ul>
          ) : (
            <p className="empty-saved">{message}</p>
          )}
          {saved.length > 0 && <p className="status-message">{message}</p>}
        </div>
      </section>

      <footer className="footer">
        <span>ORBIT STUDIO <span className="footer-dot">·</span> MADE FOR YOUR SPACE</span>
        <span>Move your pointer through the object to explore.</span>
      </footer>
    </main>
  )
}
