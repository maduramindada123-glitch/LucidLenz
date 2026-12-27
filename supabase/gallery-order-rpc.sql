-- LUCID LENZ gallery: secure customer order submission
-- Run this in Supabase SQL Editor. Customers can submit orders, but cannot mark them paid.
CREATE OR REPLACE FUNCTION public.submit_gallery_order(
  p_event_id uuid,
  p_customer_name text,
  p_customer_email text,
  p_customer_phone text,
  p_photo_ids uuid[]
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_total numeric(12,2);
  v_count integer;
  v_order_id uuid;
BEGIN
  IF p_customer_name IS NULL OR length(trim(p_customer_name)) NOT BETWEEN 2 AND 120 THEN
    RAISE EXCEPTION 'Please enter your name.';
  END IF;
  IF p_customer_email IS NULL OR length(trim(p_customer_email)) NOT BETWEEN 5 AND 200 OR position('@' in p_customer_email)=0 THEN
    RAISE EXCEPTION 'Please enter a valid email.';
  END IF;
  IF p_photo_ids IS NULL OR cardinality(p_photo_ids)=0 OR cardinality(p_photo_ids)>100 THEN
    RAISE EXCEPTION 'Select between 1 and 100 photos.';
  END IF;
  IF (SELECT count(DISTINCT x) FROM unnest(p_photo_ids) x) <> cardinality(p_photo_ids) THEN
    RAISE EXCEPTION 'Duplicate photo selection.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM gallery_events WHERE id=p_event_id AND published=true) THEN
    RAISE EXCEPTION 'Gallery is unavailable.';
  END IF;
  SELECT COALESCE(sum(COALESCE(gp.price, ge.price_per_photo)),0), count(*)
    INTO v_total, v_count
  FROM gallery_photos gp
  JOIN gallery_events ge ON ge.id=gp.event_id
  WHERE ge.id=p_event_id AND ge.published=true AND gp.published=true
    AND gp.id = ANY(p_photo_ids);
  IF v_count <> cardinality(p_photo_ids) THEN
    RAISE EXCEPTION 'One or more selected photos are unavailable.';
  END IF;
  INSERT INTO gallery_orders(event_id,customer_name,customer_email,customer_phone,selected_photo_ids,total_amount,payment_status)
  VALUES(p_event_id,trim(p_customer_name),trim(p_customer_email),nullif(trim(p_customer_phone),''),p_photo_ids,v_total,'pending')
  RETURNING id INTO v_order_id;
  RETURN v_order_id;
END;
$$;
REVOKE ALL ON FUNCTION public.submit_gallery_order(uuid,text,text,text,uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.submit_gallery_order(uuid,text,text,text,uuid[]) TO anon, authenticated;
