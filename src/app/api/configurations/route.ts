import { FINISHES, isFinishId } from '@/lib/finishes'
import { prisma } from '@/lib/prisma'

export const runtime = 'nodejs'
export const dynamic = 'force-dynamic'

export async function GET() {
  const configurations = await prisma.savedConfiguration.findMany({
    orderBy: { createdAt: 'desc' },
    take: 8,
    select: { id: true, name: true, finish: true, createdAt: true },
  })

  return Response.json(configurations)
}

export async function POST(request: Request) {
  const body: unknown = await request.json().catch(() => null)
  if (!body || typeof body !== 'object') {
    return Response.json({ error: 'Invalid configuration.' }, { status: 400 })
  }

  const { name, finish } = body as { name?: unknown; finish?: unknown }
  if (
    typeof name !== 'string' ||
    name.trim().length < 1 ||
    name.trim().length > 48 ||
    !isFinishId(finish)
  ) {
    return Response.json(
      { error: `Enter a name and choose one of: ${FINISHES.map((item) => item.label).join(', ')}.` },
      { status: 400 },
    )
  }

  const configuration = await prisma.savedConfiguration.create({
    data: { name: name.trim(), finish },
    select: { id: true, name: true, finish: true, createdAt: true },
  })

  return Response.json(configuration, { status: 201 })
}
