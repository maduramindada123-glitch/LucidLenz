-- LUCID LENZ: WeTransfer delivery link after manual payment approval
ALTER TABLE public.gallery_orders
ADD COLUMN IF NOT EXISTS delivery_url text;

-- Only return a delivery link for an approved order with a saved WeTransfer URL.
CREATE OR REPLACE FUNCTION public.get_gallery_order_wetransfer(p_order_id uuid)
RETURNS text
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT delivery_url
  FROM public.gallery_orders
  WHERE id = p_order_id
    AND payment_status = 'paid'
    AND delivery_url IS NOT NULL
    AND delivery_url ~* '^https://(www[.]wetransfer[.]com|wetransfer[.]com|we[.]tl)/'
  LIMIT 1;
$$;

REVOKE ALL ON FUNCTION public.get_gallery_order_wetransfer(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_gallery_order_wetransfer(uuid) TO anon, authenticated;
