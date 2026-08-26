-- =====================================================
-- Dashboard Pasien Database Migration
-- Complete SQL migration for Supabase (SQL Editor)
-- =====================================================

-- 1. PATIENTS TABLE
-- =====================================================
CREATE TABLE patients (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  nik TEXT,
  birth_place TEXT,
  birth_date DATE,
  dusun TEXT,
  rt TEXT,
  rw TEXT,
  desa TEXT,
  kecamatan TEXT,
  phone_number TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'waiting'
    CHECK (status IN ('waiting', 'called', 'served', 'cancelled')),
  queue_number INTEGER NOT NULL,
  queue_date DATE NOT NULL,
  registered_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_patients_queue_date ON patients(queue_date, queue_number);

-- 2. ROW LEVEL SECURITY
-- =====================================================
-- This app does not use authentication yet (internal clinic tool),
-- so policies are open to all roles. RLS stays enabled so it can be
-- tightened later (e.g. auth.uid() checks) without schema changes.
ALTER TABLE patients ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can read patients"
  ON patients FOR SELECT USING (true);

CREATE POLICY "Anyone can insert patients"
  ON patients FOR INSERT WITH CHECK (true);

CREATE POLICY "Anyone can update patients"
  ON patients FOR UPDATE USING (true);

CREATE POLICY "Anyone can delete patients"
  ON patients FOR DELETE USING (true);

-- 3. OPTIONAL REALTIME
-- =====================================================
-- Push queue changes to open screens automatically.
-- Runs as part of this migration. If you already ran an earlier
-- version of this file, run the single statement below once:
--   ALTER PUBLICATION supabase_realtime ADD TABLE patients;
ALTER PUBLICATION supabase_realtime ADD TABLE patients;
