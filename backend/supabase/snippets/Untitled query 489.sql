INSERT INTO public.subjects (name, is_active)
VALUES
    ('Music', true),
    ('Indian Classical Music', true),
    ('Western Classical Music', true),
    ('Singing', true),
    ('Indian Classical Singing', true),
    ('Western Classical Singing', true),
    ('Tabla', true),
    ('Flute', true),
    ('Harmonium', true),
    ('Sitar', true),
    ('Guitar', true),
    ('Piano', true),
    ('Keyboard', true),
    ('Violin', true),
    ('Drums', true),
    ('Western Music Theory', true),
    ('Indian Music Theory', true),
    ('Vocal Music', true),
    ('Instrumental Music', true)
ON CONFLICT (name) DO NOTHING;