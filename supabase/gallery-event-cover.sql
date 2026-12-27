-- LUCID LENZ: event cover image for the public photo gallery
ALTER TABLE public.gallery_events
ADD COLUMN IF NOT EXISTS cover_image_url text;
