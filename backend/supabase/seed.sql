-- ============================================================================
-- SWARANSH ACADEMY - SEED DATA
-- Sample data up to 10 rows per table (excluding 'subjects' table)
-- ============================================================================

-- Ensure enum values match expected case
DO $$
DECLARE
    r RECORD;
    new_value TEXT;
BEGIN
    FOR r IN
        SELECT
            n.nspname AS schema_name,
            t.typname AS enum_name,
            e.enumlabel AS old_value
        FROM pg_type t
        JOIN pg_enum e ON t.oid = e.enumtypid
        JOIN pg_namespace n ON n.oid = t.typnamespace
        WHERE n.nspname = 'public'
    LOOP
        new_value := lower(r.old_value);

        IF new_value <> r.old_value THEN
            EXECUTE format(
                'ALTER TYPE %I.%I RENAME VALUE %L TO %L',
                r.schema_name,
                r.enum_name,
                r.old_value,
                new_value
            );
        END IF;
    END LOOP;
END $$;


BEGIN;

-- ----------------------------------------------------------------------------
-- 1. CONFIG TABLE (10 key-value pairs)
-- ----------------------------------------------------------------------------
INSERT INTO public.config (key, value) VALUES
  ('admin_verification_code', 'swar@06'),
  ('swaransh_admin_image', 'assets/admin_swaransh.png'),
  ('ravi_admin_image', 'assets/admin_ravi.png'),
  ('academy_name', 'Swaransh Academy of Music & Arts'),
  ('academy_phone', '+91 98765 43210'),
  ('academy_email', 'info@swaransh-academy.com'),
  ('academy_address', '123 Performing Arts Marg, Musical Colony, India'),
  ('razorpay_enabled', 'true'),
  ('admission_open_status', 'true'),
  ('terms_version', 'v2.1_2026')
ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value;


-- ----------------------------------------------------------------------------
-- 2. AUTH USERS & PUBLIC USERS (10 users: 2 Admins, 7 Students, 1 Guest)
-- Standard RFC4122 v4 UUIDs: a0000000-0000-4000-8000-000000000001..0010
-- ----------------------------------------------------------------------------
INSERT INTO auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, recovery_sent_at, last_sign_in_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, email_change, email_change_token_new, recovery_token
) VALUES
  ('a0000000-0000-4000-8000-000000000001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'admin1@swaransh.com', '$2a$10$abcdefghijklmnopqrstuu', now(), now(), now(), '{"provider":"email","providers":["email"]}', '{"full_name":"Swaransh Admin"}', now(), now(), '', '', '', ''),
  ('a0000000-0000-4000-8000-000000000002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'admin2@swaransh.com', '$2a$10$abcdefghijklmnopqrstuu', now(), now(), now(), '{"provider":"email","providers":["email"]}', '{"full_name":"Ravi Admin"}', now(), now(), '', '', '', ''),
  ('a0000000-0000-4000-8000-000000000003', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'aarav.sharma@gmail.com', '$2a$10$abcdefghijklmnopqrstuu', now(), now(), now(), '{"provider":"google","providers":["google"]}', '{"full_name":"Aarav Sharma"}', now(), now(), '', '', '', ''),
  ('a0000000-0000-4000-8000-000000000004', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'ananya.verma@gmail.com', '$2a$10$abcdefghijklmnopqrstuu', now(), now(), now(), '{"provider":"google","providers":["google"]}', '{"full_name":"Ananya Verma"}', now(), now(), '', '', '', ''),
  ('a0000000-0000-4000-8000-000000000005', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'rohan.gupta@gmail.com', '$2a$10$abcdefghijklmnopqrstuu', now(), now(), now(), '{"provider":"google","providers":["google"]}', '{"full_name":"Rohan Gupta"}', now(), now(), '', '', '', ''),
  ('a0000000-0000-4000-8000-000000000006', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'diya.patel@gmail.com', '$2a$10$abcdefghijklmnopqrstuu', now(), now(), now(), '{"provider":"google","providers":["google"]}', '{"full_name":"Diya Patel"}', now(), now(), '', '', '', ''),
  ('a0000000-0000-4000-8000-000000000007', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'kabir.singh@gmail.com', '$2a$10$abcdefghijklmnopqrstuu', now(), now(), now(), '{"provider":"google","providers":["google"]}', '{"full_name":"Kabir Singh"}', now(), now(), '', '', '', ''),
  ('a0000000-0000-4000-8000-000000000008', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'meera.nair@gmail.com', '$2a$10$abcdefghijklmnopqrstuu', now(), now(), now(), '{"provider":"google","providers":["google"]}', '{"full_name":"Meera Nair"}', now(), now(), '', '', '', ''),
  ('a0000000-0000-4000-8000-000000000009', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'vivaan.joshi@gmail.com', '$2a$10$abcdefghijklmnopqrstuu', now(), now(), now(), '{"provider":"google","providers":["google"]}', '{"full_name":"Vivaan Joshi"}', now(), now(), '', '', '', ''),
  ('a0000000-0000-4000-8000-000000000010', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'guest.applicant@gmail.com', '$2a$10$abcdefghijklmnopqrstuu', now(), now(), now(), '{"provider":"google","providers":["google"]}', '{"full_name":"Guest Applicant"}', now(), now(), '', '', '', '')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.users (user_id, user_name, role, email, fcm_token) VALUES
  ('a0000000-0000-4000-8000-000000000001', 'Swaransh Admin', 'admin', 'admin1@swaransh.com', 'fcm_token_admin1_sample'),
  ('a0000000-0000-4000-8000-000000000002', 'Ravi Admin', 'admin', 'admin2@swaransh.com', 'fcm_token_admin2_sample'),
  ('a0000000-0000-4000-8000-000000000003', 'Aarav Sharma', 'student', 'aarav.sharma@gmail.com', 'fcm_token_student1_sample'),
  ('a0000000-0000-4000-8000-000000000004', 'Ananya Verma', 'student', 'ananya.verma@gmail.com', 'fcm_token_student2_sample'),
  ('a0000000-0000-4000-8000-000000000005', 'Rohan Gupta', 'student', 'rohan.gupta@gmail.com', 'fcm_token_student3_sample'),
  ('a0000000-0000-4000-8000-000000000006', 'Diya Patel', 'student', 'diya.patel@gmail.com', 'fcm_token_student4_sample'),
  ('a0000000-0000-4000-8000-000000000007', 'Kabir Singh', 'student', 'kabir.singh@gmail.com', 'fcm_token_student5_sample'),
  ('a0000000-0000-4000-8000-000000000008', 'Meera Nair', 'student', 'meera.nair@gmail.com', 'fcm_token_student6_sample'),
  ('a0000000-0000-4000-8000-000000000009', 'Vivaan Joshi', 'student', 'vivaan.joshi@gmail.com', 'fcm_token_student7_sample'),
  ('a0000000-0000-4000-8000-000000000010', 'Guest Applicant', 'guest', 'guest.applicant@gmail.com', NULL)
ON CONFLICT (user_id) DO UPDATE SET
  user_name = EXCLUDED.user_name,
  role = EXCLUDED.role,
  email = EXCLUDED.email;


-- ----------------------------------------------------------------------------
-- 3. COURSES TABLE (10 courses)
-- ----------------------------------------------------------------------------
INSERT INTO public.courses (course_name, duration, fees, mode, tag, maps_to_department, maps_to_subject, image_url) VALUES
  ('Hindustani Classical Vocal', '12 Months', 2500, 'offline', 'vocal', 'music', 'Hindustani Classical Vocal', 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4'),
  ('Classical Guitar Fundamentals', '6 Months', 2000, 'offline', 'instrumental', 'music', 'Guitar', 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1'),
  ('Western Piano & Keyboard Mastery', '12 Months', 3000, 'hybrid', 'instrumental', 'music', 'Piano', 'https://images.unsplash.com/photo-1520523839897-bd0b52f945a0'),
  ('Kathak Classical Dance', '12 Months', 2200, 'offline', 'vocal', 'dance', 'Kathak', 'https://images.unsplash.com/photo-1508700115892-45ecd05ae2ad'),
  ('Bollywood Choreography Workshop', '3 Months', 1500, 'online', 'vocal', 'dance', 'Bollywood Dance', 'https://images.unsplash.com/photo-1547153760-18fc86324498'),
  ('Theatre Acting & Stage Expression', '6 Months', 2500, 'offline', 'vocal', 'acting', 'Theatre Acting', 'https://images.unsplash.com/photo-1460723237483-7a6dc9d0b212'),
  ('Music Video Production & Audio Editing', '6 Months', 4000, 'hybrid', 'instrumental', 'music_video_production', 'Audio Production', 'https://images.unsplash.com/photo-1598488035139-bdbb2231ce04'),
  ('Bansuri & Classical Flute', '6 Months', 1800, 'offline', 'instrumental', 'music', 'Flute', 'https://images.unsplash.com/photo-1573871669414-010dbf73ca84'),
  ('Violin Classical & Western', '12 Months', 2800, 'offline', 'instrumental', 'music', 'Violin', 'https://images.unsplash.com/photo-1612225330812-01a9c6b355ec'),
  ('Police & Defense Pipe Band Training', '12 Months', 3500, 'offline', 'instrumental', 'music', 'Pipe Band', 'https://images.unsplash.com/photo-1526478806334-5fd488fcaabc')
ON CONFLICT DO NOTHING;


-- ----------------------------------------------------------------------------
-- 4. STUDENTS TABLE (10 active / pending students)
-- ----------------------------------------------------------------------------
INSERT INTO public.students (
  id, user_id, name, admission_type, learning_mode, department, batch,
  education_qualification, admission_status, status, start_time, end_time,
  subject, courses, dob, father_name, gender, address, religion, caste,
  scholar_no, date_of_joining, contact, email, fees, fee_type, fee_paid_till,
  image_url, allow_partial_payment
) VALUES
  (1, 'a0000000-0000-4000-8000-000000000003', 'Aarav Sharma', 'regular', 'offline', 'music', 'morning', 'high_school', 'approved', 'active', '09:00:00', '10:00:00', 'Hindustani Classical Vocal', ARRAY['Hindustani Classical Vocal'], '2005-04-12', 'Rajesh Sharma', 'male', '12 Civil Lines, Jaipur', 'Hindu', 'General', 'SA2026001', '2026-01-10', '9876543211', 'aarav.sharma@gmail.com', 2500, 'monthly', '2026-03-31', 'https://images.unsplash.com/photo-1534528741775-53994a69daeb', false),
  (2, 'a0000000-0000-4000-8000-000000000004', 'Ananya Verma', 'regular', 'offline', 'music', 'evening', 'bachelors', 'approved', 'active', '17:00:00', '18:00:00', 'Guitar', ARRAY['Classical Guitar Fundamentals'], '2003-08-22', 'Suresh Verma', 'female', '45 Park Street, Jaipur', 'Hindu', 'OBC', 'SA2026002', '2026-01-15', '9876543212', 'ananya.verma@gmail.com', 2000, 'monthly', '2026-03-31', 'https://images.unsplash.com/photo-1517841905240-472988babdf9', false),
  (3, 'a0000000-0000-4000-8000-000000000005', 'Rohan Gupta', 'regular', 'hybrid', 'music', 'morning', 'high_school', 'approved', 'active', '10:00:00', '11:00:00', 'Piano', ARRAY['Western Piano & Keyboard Mastery'], '2006-02-14', 'Vikram Gupta', 'male', '88 Raja Park, Jaipur', 'Hindu', 'General', 'SA2026003', '2026-02-01', '9876543213', 'rohan.gupta@gmail.com', 3000, 'monthly', '2026-03-31', 'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6', true),
  (4, 'a0000000-0000-4000-8000-000000000006', 'Diya Patel', 'regular', 'offline', 'dance', 'evening', 'bachelors', 'approved', 'active', '16:00:00', '17:00:00', 'Kathak', ARRAY['Kathak Classical Dance'], '2004-11-30', 'Mahesh Patel', 'female', '23 Tonk Road, Jaipur', 'Hindu', 'General', 'SA2026004', '2026-02-05', '9876543214', 'diya.patel@gmail.com', 2200, 'monthly', '2026-03-31', 'https://images.unsplash.com/photo-1524504388940-b1c1722653e1', false),
  (5, 'a0000000-0000-4000-8000-000000000007', 'Kabir Singh', 'summer_camp', 'online', 'dance', 'evening', 'primary_school', 'approved', 'active', '18:00:00', '19:00:00', 'Bollywood Dance', ARRAY['Bollywood Choreography Workshop'], '2010-06-18', 'Harpreet Singh', 'male', '67 Malviya Nagar, Jaipur', 'Sikh', 'General', 'SA2026005', '2026-02-10', '9876543215', 'kabir.singh@gmail.com', 1500, 'monthly', '2026-03-31', 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d', false),
  (6, 'a0000000-0000-4000-8000-000000000008', 'Meera Nair', 'regular', 'offline', 'acting', 'morning', 'bachelors', 'approved', 'active', '11:00:00', '12:00:00', 'Theatre Acting', ARRAY['Theatre Acting & Stage Expression'], '2002-09-09', 'Raman Nair', 'female', '19 Vaishali Nagar, Jaipur', 'Hindu', 'General', 'SA2026006', '2026-02-12', '9876543216', 'meera.nair@gmail.com', 2500, 'monthly', '2026-03-31', 'https://images.unsplash.com/photo-1494790108377-be9c29b29330', false),
  (7, 'a0000000-0000-4000-8000-000000000009', 'Vivaan Joshi', 'band_training', 'offline', 'music', 'morning', 'high_school', 'approved', 'active', '08:00:00', '09:00:00', 'Pipe Band', ARRAY['Police & Defense Pipe Band Training'], '2005-01-25', 'Alok Joshi', 'male', '102 Defense Enclave, Jaipur', 'Hindu', 'General', 'SA2026007', '2026-02-15', '9876543217', 'vivaan.joshi@gmail.com', 3500, 'monthly', '2026-03-31', 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e', true),
  (8, NULL, 'Kavya Sen', 'regular', 'offline', 'music', 'evening', 'high_school', 'approved', 'pending_payment', '16:00:00', '17:00:00', 'Flute', ARRAY['Bansuri & Classical Flute'], '2007-03-15', 'Nitin Sen', 'female', '54 Mansarovar, Jaipur', 'Hindu', 'OBC', 'SA2026008', '2026-03-01', '9876543218', 'kavya.sen@gmail.com', 1800, 'monthly', NULL, NULL, false),
  (9, NULL, 'Aditya Saxena', 'regular', 'offline', 'music', 'morning', 'bachelors', 'approved', 'active', '10:00:00', '11:00:00', 'Violin', ARRAY['Violin Classical & Western'], '2001-12-05', 'Prakash Saxena', 'male', '77 C-Scheme, Jaipur', 'Hindu', 'General', 'SA2026009', '2026-03-01', '9876543219', 'aditya.saxena@gmail.com', 2800, 'quarterly', '2026-05-31', NULL, false),
  (10, NULL, 'Riya Deshmukh', 'custom', 'hybrid', 'music_video_production', 'evening', 'masters', 'approved', 'active', '18:00:00', '19:00:00', 'Audio Production', ARRAY['Music Video Production & Audio Editing'], '1999-07-20', 'Sanjay Deshmukh', 'female', '15 Gopalpura Bypass, Jaipur', 'Hindu', 'General', 'SA2026010', '2026-03-05', '9876543220', 'riya.deshmukh@gmail.com', 4000, 'monthly', '2026-04-30', NULL, true)
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  scholar_no = EXCLUDED.scholar_no,
  email = EXCLUDED.email;

SELECT setval('students_id_seq', (SELECT MAX(id) FROM public.students));


-- ----------------------------------------------------------------------------
-- 5. ADMISSIONS TABLE (10 admission form submissions: pending, approved, declined)
-- ----------------------------------------------------------------------------
INSERT INTO public.admissions (
  id, user_id, status, name, dob, gender, father_name,
  education_qualification, contact, email, address, religion, caste,
  admission_type, learning_mode, department, batch, start_time, end_time,
  subject, courses, fees, fee_type
) VALUES
  (1, 'a0000000-0000-4000-8000-000000000003', 'approved', 'Aarav Sharma', '2005-04-12', 'male', 'Rajesh Sharma', 'high_school', '9876543211', 'aarav.sharma@gmail.com', '12 Civil Lines, Jaipur', 'Hindu', 'General', 'regular', 'offline', 'music', 'morning', '09:00:00', '10:00:00', 'Hindustani Classical Vocal', ARRAY['Hindustani Classical Vocal'], 2500.00, 'monthly'),
  (2, 'a0000000-0000-4000-8000-000000000004', 'approved', 'Ananya Verma', '2003-08-22', 'female', 'Suresh Verma', 'bachelors', '9876543212', 'ananya.verma@gmail.com', '45 Park Street, Jaipur', 'Hindu', 'OBC', 'regular', 'offline', 'music', 'evening', '17:00:00', '18:00:00', 'Guitar', ARRAY['Classical Guitar Fundamentals'], 2000.00, 'monthly'),
  (3, 'a0000000-0000-4000-8000-000000000005', 'approved', 'Rohan Gupta', '2006-02-14', 'male', 'Vikram Gupta', 'high_school', '9876543213', 'rohan.gupta@gmail.com', '88 Raja Park, Jaipur', 'Hindu', 'General', 'regular', 'hybrid', 'music', 'morning', '10:00:00', '11:00:00', 'Piano', ARRAY['Western Piano & Keyboard Mastery'], 3000.00, 'monthly'),
  (4, 'a0000000-0000-4000-8000-000000000007', 'approved', 'Kabir Singh', '2010-06-18', 'male', 'Harpreet Singh', 'primary_school', '9876543215', 'kabir.singh@gmail.com', '67 Malviya Nagar, Jaipur', 'Sikh', 'General', 'summer_camp', 'online', 'dance', 'evening', '18:00:00', '19:00:00', 'Bollywood Dance', ARRAY['Bollywood Choreography Workshop'], 1500.00, 'monthly'),
  (5, 'a0000000-0000-4000-8000-000000000010', 'pending', 'Guest Applicant', '2004-05-10', 'male', 'Ramesh Kumar', 'high_school', '9876543221', 'guest.applicant@gmail.com', '12 Green Park, Jaipur', 'Hindu', 'General', 'regular', 'offline', 'music', 'morning', '09:00:00', '10:00:00', 'Hindustani Classical Vocal', ARRAY['Hindustani Classical Vocal'], 2500.00, 'monthly'),
  (6, NULL, 'Siddharth Roy', '2003-11-12', 'male', 'Sunil Roy', 'bachelors', '9876543222', 'siddharth.roy@gmail.com', '89 Bapu Nagar, Jaipur', 'Hindu', 'General', 'regular', 'offline', 'acting', 'evening', '17:00:00', '18:00:00', 'Theatre Acting', ARRAY['Theatre Acting & Stage Expression'], 2500.00, 'monthly'),
  (7, NULL, 'Pooja Choudhary', '2005-09-25', 'female', 'Hanuman Choudhary', 'high_school', '9876543223', 'pooja.c@gmail.com', '34 Khatipura, Jaipur', 'Hindu', 'OBC', 'regular', 'offline', 'dance', 'morning', '10:00:00', '11:00:00', 'Kathak', ARRAY['Kathak Classical Dance'], 2200.00, 'monthly'),
  (8, NULL, 'Aman Meena', '2004-01-08', 'male', 'Kirodi Lal Meena', 'high_school', '9876543224', 'aman.meena@gmail.com', '101 Sanganer, Jaipur', 'Hindu', 'ST', 'band_training', 'offline', 'music', 'morning', '08:00:00', '09:00:00', 'Pipe Band', ARRAY['Police & Defense Pipe Band Training'], 3500.00, 'monthly'),
  (9, NULL, 'Isha Bhardwaj', '2002-12-19', 'female', 'Deepak Bhardwaj', 'bachelors', '9876543225', 'isha.b@gmail.com', '56 Sodala, Jaipur', 'Hindu', 'General', 'declined', 'online', 'music', 'evening', '18:00:00', '19:00:00', 'Guitar', ARRAY['Classical Guitar Fundamentals'], 2000.00, 'monthly'),
  (10, NULL, 'Tanishq Jain', '2006-07-04', 'male', 'Virendra Jain', 'high_school', '9876543226', 'tanishq.jain@gmail.com', '43 Johari Bazaar, Jaipur', 'Jain', 'General', 'declined', 'offline', 'music', 'morning', '09:00:00', '10:00:00', 'Flute', ARRAY['Bansuri & Classical Flute'], 1800.00, 'monthly')
ON CONFLICT (id) DO UPDATE SET status = EXCLUDED.status, email = EXCLUDED.email;


-- ----------------------------------------------------------------------------
-- 6. PAYMENT LEDGER TABLE (10 payment transactions)
-- ----------------------------------------------------------------------------
INSERT INTO public.payment (
  id, student_id, payment_type, amount, mode, txn_ref, paid_on, status, superseded_by, cycle_start, cycle_end, cycle_fee
) VALUES
  (1, 1, 'monthly', 250000, 'upi', 'UPI/20260110/9871', '2026-01-10 10:15:00+05:30', 'active', NULL, '2026-01-10', '2026-02-09', 250000),
  (2, 1, 'monthly', 250000, 'cash', 'CASH/20260210/01', '2026-02-10 11:30:00+05:30', 'active', NULL, '2026-02-10', '2026-03-09', 250000),
  (3, 2, 'monthly', 200000, 'upi', 'UPI/20260115/1122', '2026-01-15 17:45:00+05:30', 'active', NULL, '2026-01-15', '2026-02-14', 200000),
  (4, 2, 'monthly', 200000, 'card', 'POS/20260215/4431', '2026-02-15 18:20:00+05:30', 'active', NULL, '2026-02-15', '2026-03-14', 200000),
  (5, 3, 'monthly', 300000, 'upi', 'UPI/20260201/7890', '2026-02-01 10:05:00+05:30', 'active', NULL, '2026-02-01', '2026-02-28', 300000),
  (6, 4, 'monthly', 220000, 'cash', 'CASH/20260205/08', '2026-02-05 16:30:00+05:30', 'active', NULL, '2026-02-05', '2026-03-04', 220000),
  (7, 5, 'monthly', 150000, 'upi', 'UPI/20260210/5544', '2026-02-10 18:40:00+05:30', 'active', NULL, '2026-02-10', '2026-03-09', 150000),
  (8, 6, 'monthly', 250000, 'bank_transfer', 'NEFT/20260212/8821', '2026-02-12 12:00:00+05:30', 'active', NULL, '2026-02-12', '2026-03-11', 250000),
  (9, 7, 'monthly', 350000, 'upi', 'UPI/20260215/3311', '2026-02-15 09:10:00+05:30', 'active', NULL, '2026-02-15', '2026-03-14', 350000),
  (10, 9, 'quarterly', 840000, 'bank_transfer', 'RTGS/20260301/9900', '2026-03-01 11:00:00+05:30', 'active', NULL, '2026-03-01', '2026-05-31', 840000)
ON CONFLICT (id) DO UPDATE SET amount = EXCLUDED.amount, status = EXCLUDED.status;


-- ----------------------------------------------------------------------------
-- 7. PAYMENT_ORDER TABLE (10 Razorpay order records)
-- ----------------------------------------------------------------------------
INSERT INTO public.payment_order (
  id, student_id, razorpay_order_id, amount_paise, cycles, status,
  razorpay_payment_id, payment_id, created_at, paid_at, cycle_start, cycle_end, cycle_fee
) VALUES
  (1, 1, 'order_PXR00000000001', 250000, 1, 'paid', 'pay_PXR00000000001', 1, '2026-01-10 10:10:00+05:30', '2026-01-10 10:15:00+05:30', '2026-01-10', '2026-02-09', 250000),
  (2, 2, 'order_PXR00000000002', 200000, 1, 'paid', 'pay_PXR00000000002', 3, '2026-01-15 17:40:00+05:30', '2026-01-15 17:45:00+05:30', '2026-01-15', '2026-02-14', 200000),
  (3, 3, 'order_PXR00000000003', 300000, 1, 'paid', 'pay_PXR00000000003', 5, '2026-02-01 10:00:00+05:30', '2026-02-01 10:05:00+05:30', '2026-02-01', '2026-02-28', 300000),
  (4, 5, 'order_PXR00000000004', 150000, 1, 'paid', 'pay_PXR00000000004', 7, '2026-02-10 18:35:00+05:30', '2026-02-10 18:40:00+05:30', '2026-02-10', '2026-03-09', 150000),
  (5, 7, 'order_PXR00000000005', 350000, 1, 'paid', 'pay_PXR00000000005', 9, '2026-02-15 09:05:00+05:30', '2026-02-15 09:10:00+05:30', '2026-02-15', '2026-03-14', 350000),
  (6, 9, 'order_PXR00000000006', 840000, 3, 'paid', 'pay_PXR00000000006', 10, '2026-03-01 10:55:00+05:30', '2026-03-01 11:00:00+05:30', '2026-03-01', '2026-05-31', 840000),
  (7, 3, 'order_PXR00000000007', 300000, 1, 'created', NULL, NULL, '2026-03-10 12:00:00+05:30', NULL, '2026-03-01', '2026-03-31', 300000),
  (8, 4, 'order_PXR00000000008', 220000, 1, 'created', NULL, NULL, '2026-03-12 14:00:00+05:30', NULL, '2026-03-05', '2026-04-04', 220000),
  (9, 6, 'order_PXR00000000009', 250000, 1, 'created', NULL, NULL, '2026-03-14 15:30:00+05:30', NULL, '2026-03-12', '2026-04-11', 250000),
  (10, 8, 'order_PXR00000000010', 180000, 1, 'created', NULL, NULL, '2026-03-15 16:45:00+05:30', NULL, '2026-03-01', '2026-03-31', 180000)
ON CONFLICT (id) DO UPDATE SET status = EXCLUDED.status;


-- ----------------------------------------------------------------------------
-- 8. POSTS TABLE (10 community / announcement posts)
-- Standard RFC4122 v4 UUIDs: b0000000-0000-4000-8000-000000000001..0010
-- ----------------------------------------------------------------------------
INSERT INTO public.posts (
  id, author_id, post_type, title, content, attachment, created_at, updated_at
) VALUES
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'text', 'Welcome to Academic Session 2026', 'We are thrilled to welcome all new and returning students to Swaransh Academy of Music & Arts! Classes start this week.', NULL, '2026-01-05 10:00:00+05:30', '2026-01-05 10:00:00+05:30'),
  ('b0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000001', 'photo', 'Annual Musical Evening Highlights', 'A glimpse from our spectacular classical concert evening. Congratulations to all performers!', 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4', '2026-01-20 18:30:00+05:30', '2026-01-20 18:30:00+05:30'),
  ('b0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000002', 'text', 'Special Masterclass: Classical Vocal Tuning', 'Ravi Sir will conduct a specialized Tanpura tuning and Raga Riyaz masterclass this Sunday at 10:00 AM.', NULL, '2026-02-01 09:15:00+05:30', '2026-02-01 09:15:00+05:30'),
  ('b0000000-0000-4000-8000-000000000004', 'a0000000-0000-4000-8000-000000000001', 'photo', 'New Piano & Keyboard Lab', 'Our upgraded digital keyboard lab with weighted keys is now open for practice sessions.', 'https://images.unsplash.com/photo-1520523839897-bd0b52f945a0', '2026-02-08 14:00:00+05:30', '2026-02-08 14:00:00+05:30'),
  ('b0000000-0000-4000-8000-000000000005', 'a0000000-0000-4000-8000-000000000002', 'text', 'Police Band Recruitment Drive', 'Applications are open for qualified Pipe Band students for government recruitment trials. Contact management.', NULL, '2026-02-15 11:30:00+05:30', '2026-02-15 11:30:00+05:30'),
  ('b0000000-0000-4000-8000-000000000006', 'a0000000-0000-4000-8000-000000000001', 'photo', 'Kathak Nritya Performance', 'Students performing Teen Taal Bandish during monthly assessment showcase.', 'https://images.unsplash.com/photo-1508700115892-45ecd05ae2ad', '2026-02-22 17:00:00+05:30', '2026-02-22 17:00:00+05:30'),
  ('b0000000-0000-4000-8000-000000000007', 'a0000000-0000-4000-8000-000000000002', 'text', 'Holi Festival Holiday Notice', 'Academy will remain closed on 25th March for Holi. Classes will resume on 26th March as per schedule.', NULL, '2026-03-01 10:00:00+05:30', '2026-03-01 10:00:00+05:30'),
  ('b0000000-0000-4000-8000-000000000008', 'a0000000-0000-4000-8000-000000000001', 'photo', 'Guitar Ensemble Workshop', 'Acoustic & Classical guitar students performing harmony exercises.', 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1', '2026-03-05 16:15:00+05:30', '2026-03-05 16:15:00+05:30'),
  ('b0000000-0000-4000-8000-000000000009', 'a0000000-0000-4000-8000-000000000002', 'text', 'Logic Pro X Production Tips', 'Learn basic EQing and compression techniques in our weekend Music Video & Audio Editing sessions.', NULL, '2026-03-10 13:00:00+05:30', '2026-03-10 13:00:00+05:30'),
  ('b0000000-0000-4000-8000-000000000010', 'a0000000-0000-4000-8000-000000000001', 'photo', 'Bansuri Flute Ensemble', 'Morning batch students practicing Raga Bhairav notes.', 'https://images.unsplash.com/photo-1573871669414-010dbf73ca84', '2026-03-15 08:45:00+05:30', '2026-03-15 08:45:00+05:30')
ON CONFLICT (id) DO UPDATE SET title = EXCLUDED.title, content = EXCLUDED.content;


-- ----------------------------------------------------------------------------
-- 9. POST_LIKES TABLE (10 likes on posts)
-- ----------------------------------------------------------------------------
INSERT INTO public.post_likes (post_id, student_id, created_at) VALUES
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000003', '2026-01-05 10:30:00+05:30'),
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000004', '2026-01-05 11:00:00+05:30'),
  ('b0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000003', '2026-01-20 19:00:00+05:30'),
  ('b0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000005', '2026-01-20 19:15:00+05:30'),
  ('b0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000006', '2026-02-01 10:00:00+05:30'),
  ('b0000000-0000-4000-8000-000000000004', 'a0000000-0000-4000-8000-000000000005', '2026-02-08 14:30:00+05:30'),
  ('b0000000-0000-4000-8000-000000000005', 'a0000000-0000-4000-8000-000000000009', '2026-02-15 12:00:00+05:30'),
  ('b0000000-0000-4000-8000-000000000006', 'a0000000-0000-4000-8000-000000000006', '2026-02-22 17:30:00+05:30'),
  ('b0000000-0000-4000-8000-000000000008', 'a0000000-0000-4000-8000-000000000004', '2026-03-05 16:45:00+05:30'),
  ('b0000000-0000-4000-8000-000000000010', 'a0000000-0000-4000-8000-000000000008', '2026-03-15 09:15:00+05:30')
ON CONFLICT (post_id, student_id) DO NOTHING;


-- ----------------------------------------------------------------------------
-- 10. STUDENT_SUBJECTS & ADMISSION_SUBJECTS (10 rows each, leaving 'subjects' untouched)
-- ----------------------------------------------------------------------------
-- Note: 'subjects' table is populated automatically by migration or existing queries.
-- We seed student_subjects and admission_subjects by referencing subjects(id) dynamically.

INSERT INTO public.student_subjects (student_id, subject_id, batch, start_time, end_time, fee)
SELECT s.id, sub.id, s.batch, s.start_time, s.end_time, s.fees::NUMERIC(10, 2)
FROM public.students s
CROSS JOIN LATERAL (
    SELECT id FROM public.subjects WHERE is_active = TRUE ORDER BY id LIMIT 1
) sub
WHERE s.id <= 10
ON CONFLICT (student_id, subject_id) DO NOTHING;

INSERT INTO public.admission_subjects (admission_id, subject_id, batch, start_time, end_time, fee)
SELECT a.id, sub.id, a.batch, a.start_time, a.end_time, a.fees::NUMERIC(10, 2)
FROM public.admissions a
CROSS JOIN LATERAL (
    SELECT id FROM public.subjects WHERE is_active = TRUE ORDER BY id LIMIT 1
) sub
WHERE a.id <= 10
ON CONFLICT (admission_id, subject_id) DO NOTHING;

COMMIT;
