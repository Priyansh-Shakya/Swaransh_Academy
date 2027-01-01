INSERT INTO public.config (key, value)
VALUES ('billing_start_date', '2027-01-01')
ON CONFLICT (key) DO NOTHING;
