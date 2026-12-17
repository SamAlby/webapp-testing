'use client'

import dynamic from 'next/dynamic'

const ProductViewer = dynamic(() => import('./product-viewer'), {
  ssr: false,
  loading: () => (
    <div className="viewer-loading" aria-label="Loading 3D viewer">
      <span className="loader-orbit" />
      <span>Preparing the studio</span>
    </div>
  ),
})

export default ProductViewer
