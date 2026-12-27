-- LUCID LENZ: gallery bank-transfer slip upload and manual approval
-- Run once in Supabase SQL Editor. Does not enable automatic PayHere payments.
ALTER TABLE public.gallery_orders ADD COLUMN IF NOT EXISTS payment_proof_path text;
INSERT INTO storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
VALUES ('gallery-payment-proofs','gallery-payment-proofs',false,5242880,ARRAY['image/jpeg','image/png','application/pdf'])
ON CONFLICT (id) DO UPDATE SET public=false,file_size_limit=5242880,allowed_mime_types=ARRAY['image/jpeg','image/png','application/pdf'];
DROP POLICY IF EXISTS "Customers upload pending gallery payment slips" ON storage.objects;
CREATE POLICY "Customers upload pending gallery payment slips" ON storage.objects FOR INSERT TO anon,authenticated
WITH CHECK (bucket_id='gallery-payment-proofs' AND (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
AND EXISTS (SELECT 1 FROM public.gallery_orders o WHERE o.id::text=(storage.foldername(name))[1] AND o.payment_status='pending'));
DROP POLICY IF EXISTS "Admins view gallery payment slips" ON storage.objects;
CREATE POLICY "Admins view gallery payment slips" ON storage.objects FOR SELECT TO authenticated
USING (bucket_id='gallery-payment-proofs' AND public.is_admin());
CREATE OR REPLACE FUNCTION public.submit_gallery_payment_proof(p_order_id uuid,p_storage_path text)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
BEGIN
 IF p_storage_path IS NULL OR split_part(p_storage_path,'/',1)<>p_order_id::text OR length(p_storage_path)>500 THEN RAISE EXCEPTION 'Invalid payment slip path.'; END IF;
 UPDATE public.gallery_orders SET payment_proof_path=p_storage_path WHERE id=p_order_id AND payment_status='pending';
 IF NOT FOUND THEN RAISE EXCEPTION 'Order not found or payment is no longer pending.'; END IF;
 RETURN true;
END; $$;
REVOKE ALL ON FUNCTION public.submit_gallery_payment_proof(uuid,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.submit_gallery_payment_proof(uuid,text) TO anon,authenticated;
