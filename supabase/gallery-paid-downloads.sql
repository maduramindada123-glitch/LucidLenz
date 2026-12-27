-- LUCID LENZ: secure customer download access after manual payment approval
-- Run in Supabase SQL Editor.

-- Permit reading originals only when the photo belongs to a PAID order.
DROP POLICY IF EXISTS "Customers download originals for paid gallery orders" ON storage.objects;
CREATE POLICY "Customers download originals for paid gallery orders"
ON storage.objects FOR SELECT TO anon, authenticated
USING (
  bucket_id = 'gallery-originals'
  AND EXISTS (
    SELECT 1
    FROM public.gallery_photos gp
    JOIN public.gallery_orders go
      ON go.event_id = gp.event_id
     AND gp.id = ANY(go.selected_photo_ids)
    WHERE gp.original_path = storage.objects.name
      AND go.payment_status = 'paid'
  )
);

-- Only return original paths when the supplied order is paid.
CREATE OR REPLACE FUNCTION public.get_gallery_order_downloads(p_order_id uuid)
RETURNS TABLE(photo_id uuid, original_path text)
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT gp.id, gp.original_path
  FROM public.gallery_orders go
  JOIN public.gallery_photos gp
    ON gp.event_id = go.event_id
   AND gp.id = ANY(go.selected_photo_ids)
  WHERE go.id = p_order_id
    AND go.payment_status = 'paid'
    AND gp.published = true
  ORDER BY gp.created_at;
$$;

REVOKE ALL ON FUNCTION public.get_gallery_order_downloads(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_gallery_order_downloads(uuid) TO anon, authenticated;
