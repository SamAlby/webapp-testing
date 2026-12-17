CREATE TABLE "SavedConfiguration" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "finish" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "SavedConfiguration_pkey" PRIMARY KEY ("id")
);
