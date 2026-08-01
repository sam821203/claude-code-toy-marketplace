-- Base table privileges were never granted to anon/authenticated, so every direct
-- client CRUD call (RLS notwithstanding) was rejected with 42501 before RLS ran.
-- Grants below match exactly what each table's existing RLS policies already permit.

-- profiles: owner-only read/write
GRANT SELECT, INSERT, UPDATE ON public.profiles TO authenticated;

-- products: public read, owner write
GRANT SELECT ON public.products TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.products TO authenticated;

-- product_images: public read, owner write (ownership enforced via product_id in RLS)
GRANT SELECT ON public.product_images TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.product_images TO authenticated;

-- saved_products: owner-only read/write
GRANT SELECT, INSERT, UPDATE, DELETE ON public.saved_products TO authenticated;

-- messages: participant-only read/write
GRANT SELECT, INSERT, UPDATE, DELETE ON public.messages TO authenticated;
