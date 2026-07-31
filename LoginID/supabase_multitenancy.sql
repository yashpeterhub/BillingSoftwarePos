-- =====================================================================
-- 👥 MULTI-TENANCY ENABLEMENT - PRODUCT ISOLATION FOR MULTIPLE USERS
-- =====================================================================
-- Paste this script into your Supabase SQL Editor (Dashboard > SQL Editor > New Query)
-- and click "Run" to partition your products by logged-in user!

-- 1. Safely add 'user_id' column to the 'products' table
-- It defaults to auth.uid() so that whenever a product is added, it is automatically
-- assigned to the client/customer currently logged in!
ALTER TABLE public.products 
ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE DEFAULT auth.uid();

-- 2. Link any existing items without an owner to your first user (to protect old records)
UPDATE public.products 
SET user_id = (SELECT id FROM auth.users LIMIT 1) 
WHERE user_id IS NULL AND (SELECT COUNT(*) FROM auth.users) > 0;

-- 3. Enable Row-Level Security on products
-- This guarantees that Supabase will isolate product lists for each client
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;

-- 4. Create the policies (drops them first to avoid duplicate errors)

-- Policy A: Clients can only see their own products
DROP POLICY IF EXISTS "Users can only select their own products" ON public.products;
CREATE POLICY "Users can only select their own products" 
ON public.products FOR SELECT 
USING (auth.uid() = user_id);

-- Policy B: Clients can only insert their own products
DROP POLICY IF EXISTS "Users can only insert their own products" ON public.products;
CREATE POLICY "Users can only insert their own products" 
ON public.products FOR INSERT 
WITH CHECK (auth.uid() = user_id);

-- Policy C: Clients can only update their own products
DROP POLICY IF EXISTS "Users can only update their own products" ON public.products;
CREATE POLICY "Users can only update their own products" 
ON public.products FOR UPDATE 
USING (auth.uid() = user_id);

-- Policy D: Clients can only delete their own products
DROP POLICY IF EXISTS "Users can only delete their own products" ON public.products;
CREATE POLICY "Users can only delete their own products" 
ON public.products FOR DELETE 
USING (auth.uid() = user_id);
