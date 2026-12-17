'use client'

import { Canvas } from '@react-three/fiber'
import { OrbitControls } from '@react-three/drei'
import { getFinish, type FinishId } from '@/lib/finishes'

function Lamp({ finish }: { finish: FinishId }) {
  const colors = getFinish(finish)

  return (
    <group position={[0, -0.85, 0]}>
      <mesh castShadow receiveShadow position={[0, 0.12, 0]}>
        <cylinderGeometry args={[0.73, 0.82, 0.2, 48]} />
        <meshStandardMaterial color={colors.accent} metalness={0.68} roughness={0.28} />
      </mesh>
      <mesh castShadow position={[0, 1.02, 0]}>
        <cylinderGeometry args={[0.09, 0.12, 1.65, 24]} />
        <meshStandardMaterial color={colors.accent} metalness={0.72} roughness={0.25} />
      </mesh>
      <mesh castShadow position={[0, 1.98, 0]}>
        <sphereGeometry args={[0.17, 24, 24]} />
        <meshStandardMaterial color={colors.accent} metalness={0.58} roughness={0.3} />
      </mesh>
      <mesh castShadow position={[0, 2.05, 0]} rotation={[Math.PI, 0, 0]}>
        <coneGeometry args={[0.9, 0.78, 48, 1, true]} />
        <meshStandardMaterial
          color={colors.color}
          metalness={0.2}
          roughness={0.34}
          side={2}
        />
      </mesh>
      <mesh position={[0, 1.8, 0]}>
        <sphereGeometry args={[0.2, 24, 24]} />
        <meshStandardMaterial color="#ffe6ae" emissive="#ffc95d" emissiveIntensity={1.8} />
      </mesh>
      <pointLight color="#ffd990" intensity={18} distance={5} position={[0, 1.7, 0]} />
    </group>
  )
}

export default function ProductViewer({ finish }: { finish: FinishId }) {
  return (
    <div className="viewer-canvas" data-testid="product-viewer" aria-label="Interactive 3D lamp preview">
      <Canvas
        camera={{ position: [4.2, 3.2, 5.8], fov: 34 }}
        dpr={[1, 1.5]}
        gl={{ antialias: true, powerPreference: 'low-power' }}
      >
        <color attach="background" args={['#e9edf3']} />
        <hemisphereLight args={['#ffffff', '#8a98aa', 2.1]} />
        <directionalLight castShadow position={[3, 6, 4]} intensity={3} />
        <Lamp finish={finish} />
        <OrbitControls
          makeDefault
          target={[0, 0.75, 0]}
          minDistance={4}
          maxDistance={9}
          minPolarAngle={0.35}
          maxPolarAngle={Math.PI * 0.78}
          enableDamping
        />
      </Canvas>
      <div className="viewer-caption"><span className="status-dot" /> Drag to explore</div>
    </div>
  )
}
