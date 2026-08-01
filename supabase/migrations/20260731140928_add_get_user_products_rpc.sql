-- RPC for a user's own product listings (avoids direct table SELECT, which RLS blocks for anon/authenticated)
CREATE FUNCTION public.get_user_products()
RETURNS TABLE (
  id uuid,
  product_name text,
  price numeric,
  color text,
  leather text,
  year_purchased integer,
  stamp text,
  location text,
  description text,
  created_at timestamptz,
  first_image_url text
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    p.id,
    p.product_name,
    p.price,
    p.color,
    p.leather,
    p.year_purchased,
    p.stamp,
    p.location,
    p.description,
    p.created_at,
    pi.image_url AS first_image_url
  FROM public.products p
  LEFT JOIN LATERAL (
    SELECT image_url
    FROM public.product_images
    WHERE product_id = p.id
    ORDER BY created_at ASC
    LIMIT 1
  ) pi ON TRUE
  WHERE p.user_id = auth.uid()
  ORDER BY p.created_at DESC;
$$;

GRANT EXECUTE ON FUNCTION public.get_user_products() TO authenticated;
