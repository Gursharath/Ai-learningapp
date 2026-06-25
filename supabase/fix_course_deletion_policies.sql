-- Supabase SQL Script to Fix Course Deletion RLS Policies
-- Run this in your Supabase SQL Editor (https://supabase.com/dashboard/project/_/sql)

-- 1. FIX COURSES TABLE POLICIES
-- Ensure RLS is enabled
alter table public.courses enable row level security;

-- Drop existing policies that might conflict or block delete permissions
drop policy if exists "Allow read access to all courses" on public.courses;
drop policy if exists "Allow insert/update to courses by authenticated" on public.courses;
drop policy if exists "Allow authenticated users to manage courses" on public.courses;
drop policy if exists "Allow delete to courses by authenticated" on public.courses;
drop policy if exists "Allow authenticated users all access to courses" on public.courses;

-- Recreate policies:
-- Anyone (including unauthenticated/anon) can view courses
create policy "Allow read access to all courses" on public.courses 
  for select 
  using (true);

-- Authenticated users can do EVERYTHING (select, insert, update, delete) on courses
create policy "Allow authenticated users all access to courses" on public.courses 
  for all 
  using (auth.uid() is not null);


-- 2. FIX LESSONS TABLE POLICIES (for Cascade deletion)
-- Ensure RLS is enabled
alter table public.lessons enable row level security;

-- Drop existing policies
drop policy if exists "Allow read access to all lessons" on public.lessons;
drop policy if exists "Allow admin/creators all access to lessons" on public.lessons;
drop policy if exists "Allow authenticated users all access to lessons" on public.lessons;

-- Anyone can view lessons
create policy "Allow read access to all lessons" on public.lessons 
  for select 
  using (true);

-- Authenticated users can manage lessons
create policy "Allow authenticated users all access to lessons" on public.lessons 
  for all 
  using (auth.uid() is not null);


-- 3. FIX ENROLLMENTS TABLE POLICIES
-- Ensure RLS is enabled
alter table public.enrollments enable row level security;

-- Drop existing policies
drop policy if exists "Users can view own enrollments" on public.enrollments;
drop policy if exists "Users can insert own enrollments" on public.enrollments;
drop policy if exists "Users can update own enrollments" on public.enrollments;
drop policy if exists "Users can delete own enrollments" on public.enrollments;

-- Users can manage their own enrollments
create policy "Users can view own enrollments" on public.enrollments for select using (auth.uid() = user_id);
create policy "Users can insert own enrollments" on public.enrollments for insert with check (auth.uid() = user_id);
create policy "Users can update own enrollments" on public.enrollments for update using (auth.uid() = user_id);
create policy "Users can delete own enrollments" on public.enrollments for delete using (auth.uid() = user_id);
