-- =====================================================================
-- 💼 SHRINGAR MANDIR POS - EMPLOYEE AUTHORIZATION DATABASE SETUP
-- =====================================================================
-- Run this script in your Supabase SQL Editor to authorize employee IDs securely!

-- 1. Create the employees authorization registry table
CREATE TABLE IF NOT EXISTS public.employees (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    owner_id UUID REFERENCES public.clients(id) ON DELETE CASCADE NOT NULL,
    employee_id TEXT NOT NULL,
    name TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 2. Enable Row-Level Security
ALTER TABLE public.employees ENABLE ROW LEVEL SECURITY;

-- Policy A: Owners can manage (Select, Insert, Update, Delete) their own employees
DROP POLICY IF EXISTS "Owners can manage their employees" ON public.employees;
CREATE POLICY "Owners can manage their employees" 
ON public.employees FOR ALL 
USING (auth.uid() = owner_id);

-- Policy B: Allow check during registration to read existing records
DROP POLICY IF EXISTS "Allow anyone to query employee match during registration" ON public.employees;
CREATE POLICY "Allow anyone to query employee match during registration" 
ON public.employees FOR SELECT 
USING (true);
