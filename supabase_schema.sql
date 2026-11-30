-- ============================================================================
-- EduPresence — Centralised School Attendance Platform (DSI 31)
-- PostgreSQL / Supabase schema, security policies and demonstration seeds.
--
-- Internal identifiers and status values are kept in French for compatibility
-- with the Flutter models. Every label exposed in the UI is in English.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ----------------------------------------------------------------------------
-- 1. Core tables
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.classes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT UNIQUE NOT NULL,
    label TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.matieres (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT UNIQUE NOT NULL,
    label TEXT NOT NULL,
    coefficient INT DEFAULT 1 NOT NULL,
    max_absences_allowed INT DEFAULT 3 NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('etudiant', 'enseignant', 'directeur')),
    class_id UUID REFERENCES public.classes(id) ON DELETE SET NULL,
    avatar_url TEXT,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- Interactive timetable: the convergence point for every attendance action.
CREATE TABLE IF NOT EXISTS public.seances (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    matiere_id UUID NOT NULL REFERENCES public.matieres(id) ON DELETE CASCADE,
    enseignant_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    class_id UUID NOT NULL REFERENCES public.classes(id) ON DELETE CASCADE,
    date_seance DATE NOT NULL,
    heure_debut TIME NOT NULL,
    heure_fin TIME NOT NULL,
    salle TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'planifiee'
        CHECK (status IN ('planifiee', 'en_cours', 'terminee', 'annulee')),
    auto_declaration_ouverte BOOLEAN DEFAULT false NOT NULL,
    code_pin TEXT,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- Attendance register: teacher roll calls, student self-declarations and
-- administration corrections.
CREATE TABLE IF NOT EXISTS public.presences (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    seance_id UUID NOT NULL REFERENCES public.seances(id) ON DELETE CASCADE,
    etudiant_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    status TEXT NOT NULL DEFAULT 'absent'
        CHECK (status IN ('present', 'absent', 'retard', 'justifie')),
    declaration_type TEXT NOT NULL DEFAULT 'enseignant'
        CHECK (declaration_type IN ('auto_declare', 'enseignant', 'admin')),
    declared_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    validated_at TIMESTAMPTZ,
    validated_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    UNIQUE(seance_id, etudiant_id)
);

-- Absence claims: student evidence, teacher recommendation, director decision.
CREATE TABLE IF NOT EXISTS public.reclamations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    presence_id UUID NOT NULL REFERENCES public.presences(id) ON DELETE CASCADE,
    etudiant_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    motif TEXT NOT NULL,
    piece_jointe_url TEXT,
    status TEXT NOT NULL DEFAULT 'en_attente'
        CHECK (status IN ('en_attente', 'avis_enseignant', 'validee', 'rejetee')),
    avis_enseignant TEXT,
    decision_directeur TEXT,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    resolved_at TIMESTAMPTZ
);

-- Immutable event trail used by the director for full auditability.
CREATE TABLE IF NOT EXISTS public.audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    user_email TEXT,
    action TEXT NOT NULL,
    target_table TEXT NOT NULL,
    target_id UUID,
    old_values JSONB,
    new_values JSONB,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_seances_date ON public.seances(date_seance);
CREATE INDEX IF NOT EXISTS idx_seances_teacher ON public.seances(enseignant_id);
CREATE INDEX IF NOT EXISTS idx_presences_student ON public.presences(etudiant_id);
CREATE INDEX IF NOT EXISTS idx_presences_seance ON public.presences(seance_id);
CREATE INDEX IF NOT EXISTS idx_reclamations_status ON public.reclamations(status);
CREATE INDEX IF NOT EXISTS idx_audit_created ON public.audit_logs(created_at DESC);

-- ----------------------------------------------------------------------------
-- 2. Row Level Security
-- ----------------------------------------------------------------------------

ALTER TABLE public.classes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.matieres ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seances ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.presences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reclamations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

-- Demonstration policies. In production, replace them with policies scoped to
-- auth.uid() and the role stored in public.profiles.
DROP POLICY IF EXISTS "Public classes access" ON public.classes;
DROP POLICY IF EXISTS "Public matieres access" ON public.matieres;
DROP POLICY IF EXISTS "Public profiles access" ON public.profiles;
DROP POLICY IF EXISTS "Public seances access" ON public.seances;
DROP POLICY IF EXISTS "Public presences access" ON public.presences;
DROP POLICY IF EXISTS "Public reclamations access" ON public.reclamations;
DROP POLICY IF EXISTS "Public audit_logs access" ON public.audit_logs;

CREATE POLICY "Public classes access" ON public.classes
    FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public matieres access" ON public.matieres
    FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public profiles access" ON public.profiles
    FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public seances access" ON public.seances
    FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public presences access" ON public.presences
    FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public reclamations access" ON public.reclamations
    FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public audit_logs access" ON public.audit_logs
    FOR ALL USING (true) WITH CHECK (true);

-- ----------------------------------------------------------------------------
-- 3. Demonstration dataset (matches lib/data/demo_data.dart)
-- ----------------------------------------------------------------------------

INSERT INTO public.classes (id, code, label)
VALUES
    ('11111111-1111-1111-1111-111111111111', 'DSI31', 'DSI 3.1 — Computer Science'),
    ('22222222-2222-2222-2222-222222222222', 'DSI32', 'DSI 3.2 — Computer Science')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.matieres (id, code, label, coefficient, max_absences_allowed)
VALUES
    ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'MOB-CROSS', 'Cross-Platform Development (Flutter)', 3, 3),
    ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'DEV-WEB', 'Web Development & Frameworks', 3, 3),
    ('cccccccc-cccc-cccc-cccc-cccccccccccc', 'CLOUD-OPS', 'Cloud Computing & DevOps', 2, 2),
    ('dddddddd-dddd-dddd-dddd-dddddddddddd', 'ANG-PRO', 'Professional English', 1, 2)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles (id, email, full_name, role, class_id)
VALUES
    ('99999999-9999-9999-9999-999999999999', 'director@dsi31.edu', 'Dr. Moncef Ben Salem', 'directeur', NULL),
    ('88888888-8888-8888-8888-888888888888', 'yassine.trabelsi@dsi31.edu', 'Pr. Yassine Trabelsi', 'enseignant', NULL),
    ('77777777-7777-7777-7777-777777777771', 'iheb.najjar@dsi31.edu', 'Iheb Najjar', 'etudiant', '11111111-1111-1111-1111-111111111111'),
    ('77777777-7777-7777-7777-777777777772', 'sarah.khalil@dsi31.edu', 'Sarah Khalil', 'etudiant', '11111111-1111-1111-1111-111111111111'),
    ('77777777-7777-7777-7777-777777777773', 'ahmed.mansour@dsi31.edu', 'Ahmed Mansour', 'etudiant', '11111111-1111-1111-1111-111111111111'),
    ('77777777-7777-7777-7777-777777777774', 'mariem.ayadi@dsi31.edu', 'Mariem Ayadi', 'etudiant', '11111111-1111-1111-1111-111111111111'),
    ('77777777-7777-7777-7777-777777777775', 'nour.benamor@dsi31.edu', 'Nour Ben Amor', 'etudiant', '11111111-1111-1111-1111-111111111111'),
    ('77777777-7777-7777-7777-777777777776', 'omar.gharbi@dsi31.edu', 'Omar Gharbi', 'etudiant', '11111111-1111-1111-1111-111111111111')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.seances (
    id, matiere_id, enseignant_id, class_id, date_seance,
    heure_debut, heure_fin, salle, status, auto_declaration_ouverte, code_pin
)
VALUES
    ('20000000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE - 2, '08:30', '10:00', 'CS Lab 3', 'terminee', false, NULL),
    ('20000000-0000-0000-0000-000000000002', 'dddddddd-dddd-dddd-dddd-dddddddddddd', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE - 2, '10:15', '11:45', 'Room 112', 'terminee', false, NULL),
    ('20000000-0000-0000-0000-000000000003', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE - 1, '08:30', '10:00', 'Web Studio', 'terminee', false, NULL),
    ('20000000-0000-0000-0000-000000000004', 'cccccccc-cccc-cccc-cccc-cccccccccccc', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE - 1, '14:00', '15:30', 'Room 204', 'terminee', false, NULL),
    ('20000000-0000-0000-0000-000000000005', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE, '08:30', '10:00', 'CS Lab 3', 'en_cours', true, '1234'),
    ('20000000-0000-0000-0000-000000000006', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE, '10:15', '11:45', 'Web Studio', 'planifiee', false, NULL),
    ('20000000-0000-0000-0000-000000000007', 'cccccccc-cccc-cccc-cccc-cccccccccccc', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE, '14:00', '15:30', 'Room 204', 'planifiee', false, NULL),
    ('20000000-0000-0000-0000-000000000008', 'dddddddd-dddd-dddd-dddd-dddddddddddd', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE + 1, '08:30', '10:00', 'Room 112', 'planifiee', false, NULL),
    ('20000000-0000-0000-0000-000000000009', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE + 1, '10:15', '11:45', 'CS Lab 3', 'planifiee', false, NULL),
    ('20000000-0000-0000-0000-000000000010', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE + 2, '14:00', '15:30', 'Web Studio', 'planifiee', false, NULL)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.presences (
    id, seance_id, etudiant_id, status, declaration_type,
    declared_at, validated_at, validated_by
)
VALUES
    -- Two days ago — Cross-Platform Development
    ('30000000-0000-0000-0000-000000000101', '20000000-0000-0000-0000-000000000001', '77777777-7777-7777-7777-777777777771', 'present', 'enseignant', now() - INTERVAL '2 days', now() - INTERVAL '2 days', '88888888-8888-8888-8888-888888888888'),
    ('30000000-0000-0000-0000-000000000102', '20000000-0000-0000-0000-000000000001', '77777777-7777-7777-7777-777777777772', 'present', 'enseignant', now() - INTERVAL '2 days', now() - INTERVAL '2 days', '88888888-8888-8888-8888-888888888888'),
    ('30000000-0000-0000-0000-000000000103', '20000000-0000-0000-0000-000000000001', '77777777-7777-7777-7777-777777777773', 'absent',  'enseignant', now() - INTERVAL '2 days', now() - INTERVAL '2 days', '88888888-8888-8888-8888-888888888888'),
    ('30000000-0000-0000-0000-000000000104', '20000000-0000-0000-0000-000000000001', '77777777-7777-7777-7777-777777777774', 'retard',  'enseignant', now() - INTERVAL '2 days', now() - INTERVAL '2 days', '88888888-8888-8888-8888-888888888888'),
    -- Two days ago — Professional English
    ('30000000-0000-0000-0000-000000000201', '20000000-0000-0000-0000-000000000002', '77777777-7777-7777-7777-777777777771', 'present', 'enseignant', now() - INTERVAL '2 days', now() - INTERVAL '2 days', '88888888-8888-8888-8888-888888888888'),
    ('30000000-0000-0000-0000-000000000202', '20000000-0000-0000-0000-000000000002', '77777777-7777-7777-7777-777777777772', 'retard',  'enseignant', now() - INTERVAL '2 days', now() - INTERVAL '2 days', '88888888-8888-8888-8888-888888888888'),
    ('30000000-0000-0000-0000-000000000203', '20000000-0000-0000-0000-000000000002', '77777777-7777-7777-7777-777777777773', 'absent',  'enseignant', now() - INTERVAL '2 days', now() - INTERVAL '2 days', '88888888-8888-8888-8888-888888888888'),
    ('30000000-0000-0000-0000-000000000204', '20000000-0000-0000-0000-000000000002', '77777777-7777-7777-7777-777777777774', 'present', 'enseignant', now() - INTERVAL '2 days', now() - INTERVAL '2 days', '88888888-8888-8888-8888-888888888888'),
    -- Yesterday — Web Development
    ('30000000-0000-0000-0000-000000000301', '20000000-0000-0000-0000-000000000003', '77777777-7777-7777-7777-777777777771', 'retard',  'enseignant', now() - INTERVAL '1 day', now() - INTERVAL '1 day', '88888888-8888-8888-8888-888888888888'),
    ('30000000-0000-0000-0000-000000000302', '20000000-0000-0000-0000-000000000003', '77777777-7777-7777-7777-777777777772', 'present', 'enseignant', now() - INTERVAL '1 day', now() - INTERVAL '1 day', '88888888-8888-8888-8888-888888888888'),
    ('30000000-0000-0000-0000-000000000303', '20000000-0000-0000-0000-000000000003', '77777777-7777-7777-7777-777777777773', 'absent',  'enseignant', now() - INTERVAL '1 day', now() - INTERVAL '1 day', '88888888-8888-8888-8888-888888888888'),
    ('30000000-0000-0000-0000-000000000304', '20000000-0000-0000-0000-000000000003', '77777777-7777-7777-7777-777777777774', 'present', 'enseignant', now() - INTERVAL '1 day', now() - INTERVAL '1 day', '88888888-8888-8888-8888-888888888888'),
    -- Yesterday — Cloud Computing
    ('30000000-0000-0000-0000-000000000401', '20000000-0000-0000-0000-000000000004', '77777777-7777-7777-7777-777777777771', 'absent',  'enseignant', now() - INTERVAL '1 day', now() - INTERVAL '1 day', '88888888-8888-8888-8888-888888888888'),
    ('30000000-0000-0000-0000-000000000402', '20000000-0000-0000-0000-000000000004', '77777777-7777-7777-7777-777777777772', 'present', 'enseignant', now() - INTERVAL '1 day', now() - INTERVAL '1 day', '88888888-8888-8888-8888-888888888888'),
    ('30000000-0000-0000-0000-000000000403', '20000000-0000-0000-0000-000000000004', '77777777-7777-7777-7777-777777777773', 'justifie', 'admin', now() - INTERVAL '1 day', now() - INTERVAL '1 day', '99999999-9999-9999-9999-999999999999'),
    ('30000000-0000-0000-0000-000000000404', '20000000-0000-0000-0000-000000000004', '77777777-7777-7777-7777-777777777774', 'justifie', 'admin', now() - INTERVAL '1 day', now() - INTERVAL '1 day', '99999999-9999-9999-9999-999999999999'),
    -- Today — Cross-Platform Development (pending self-declarations)
    ('30000000-0000-0000-0000-000000000501', '20000000-0000-0000-0000-000000000005', '77777777-7777-7777-7777-777777777771', 'present', 'auto_declare', now() - INTERVAL '25 minutes', NULL, NULL),
    ('30000000-0000-0000-0000-000000000502', '20000000-0000-0000-0000-000000000005', '77777777-7777-7777-7777-777777777772', 'present', 'auto_declare', now() - INTERVAL '22 minutes', NULL, NULL),
    ('30000000-0000-0000-0000-000000000503', '20000000-0000-0000-0000-000000000005', '77777777-7777-7777-7777-777777777773', 'absent',  'enseignant', now() - INTERVAL '18 minutes', now() - INTERVAL '18 minutes', '88888888-8888-8888-8888-888888888888'),
    ('30000000-0000-0000-0000-000000000504', '20000000-0000-0000-0000-000000000005', '77777777-7777-7777-7777-777777777774', 'present', 'enseignant', now() - INTERVAL '18 minutes', now() - INTERVAL '18 minutes', '88888888-8888-8888-8888-888888888888')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.reclamations (
    id, presence_id, etudiant_id, motif, piece_jointe_url,
    status, avis_enseignant, decision_directeur, created_at, resolved_at
)
VALUES
    (
        '40000000-0000-0000-0000-000000000001',
        '30000000-0000-0000-0000-000000000401',
        '77777777-7777-7777-7777-777777777771',
        '[Medical certificate] Hospital appointment for a chronic migraine. The medical certificate is attached to this claim.',
        'https://storage.supabase.co/evidence/medical-certificate.pdf',
        'en_attente', NULL, NULL, now() - INTERVAL '3 hours', NULL
    ),
    (
        '40000000-0000-0000-0000-000000000002',
        '30000000-0000-0000-0000-000000000103',
        '77777777-7777-7777-7777-777777777773',
        '[Transport delay] The regional train was cancelled and the replacement bus arrived after the roll call. Transport receipt attached.',
        'https://storage.supabase.co/evidence/transport-receipt.pdf',
        'avis_enseignant',
        'Favourable — the transport certificate is consistent with the delay. Recommend converting the absence to excused.',
        NULL, now() - INTERVAL '1 day 4 hours', NULL
    ),
    (
        '40000000-0000-0000-0000-000000000003',
        '30000000-0000-0000-0000-000000000203',
        '77777777-7777-7777-7777-777777777773',
        '[Other force majeure] Personal matter.',
        NULL,
        'rejetee',
        'Unfavourable — no supporting document was attached to the claim.',
        'Rejected: the claim was submitted after the 48-hour window and no evidence was provided.',
        now() - INTERVAL '3 days', now() - INTERVAL '2 days'
    ),
    (
        '40000000-0000-0000-0000-000000000004',
        '30000000-0000-0000-0000-000000000403',
        '77777777-7777-7777-7777-777777777773',
        '[Medical certificate] Dental surgery. A signed certificate from the clinic was uploaded.',
        'https://storage.supabase.co/evidence/dental-surgery.pdf',
        'validee',
        'Favourable — certificate verified by the teacher.',
        'Approved: absence converted to excused in accordance with the institution attendance policy.',
        now() - INTERVAL '3 days 2 hours', now() - INTERVAL '2 days 5 hours'
    )
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.audit_logs (
    id, user_id, user_email, action, target_table, target_id, new_values, created_at
)
VALUES
    (
        '50000000-0000-0000-0000-000000000001',
        '88888888-8888-8888-8888-888888888888',
        'yassine.trabelsi@dsi31.edu',
        'DECLARATION_OPENED',
        'seances',
        '20000000-0000-0000-0000-000000000005',
        jsonb_build_object(
            'description', 'Opened self-declaration for Cross-Platform Development (Flutter) with a 4-digit PIN.',
            'category', 'declarations',
            'actor_role', 'enseignant'
        ),
        now() - INTERVAL '40 minutes'
    ),
    (
        '50000000-0000-0000-0000-000000000002',
        '77777777-7777-7777-7777-777777777771',
        'iheb.najjar@dsi31.edu',
        'SELF_DECLARATION',
        'presences',
        '30000000-0000-0000-0000-000000000501',
        jsonb_build_object(
            'description', 'Self-declared attendance for Cross-Platform Development (Flutter) using the session PIN.',
            'category', 'attendance',
            'actor_role', 'etudiant'
        ),
        now() - INTERVAL '25 minutes'
    ),
    (
        '50000000-0000-0000-0000-000000000003',
        '77777777-7777-7777-7777-777777777771',
        'iheb.najjar@dsi31.edu',
        'CLAIM_SUBMITTED',
        'reclamations',
        '40000000-0000-0000-0000-000000000001',
        jsonb_build_object(
            'description', 'Submitted a medical claim for the Cloud Computing & DevOps absence.',
            'category', 'claims',
            'actor_role', 'etudiant'
        ),
        now() - INTERVAL '3 hours'
    ),
    (
        '50000000-0000-0000-0000-000000000004',
        '88888888-8888-8888-8888-888888888888',
        'yassine.trabelsi@dsi31.edu',
        'TEACHER_OPINION',
        'reclamations',
        '40000000-0000-0000-0000-000000000002',
        jsonb_build_object(
            'description', 'Recommended approval of Ahmed Mansour''s transport-delay claim for Cross-Platform Development.',
            'category', 'claims',
            'actor_role', 'enseignant'
        ),
        now() - INTERVAL '1 day 2 hours'
    ),
    (
        '50000000-0000-0000-0000-000000000005',
        '99999999-9999-9999-9999-999999999999',
        'director@dsi31.edu',
        'DIRECTOR_DECISION',
        'reclamations',
        '40000000-0000-0000-0000-000000000004',
        jsonb_build_object(
            'description', 'Approved Ahmed Mansour''s dental-surgery claim. The absence was converted to excused.',
            'category', 'claims',
            'actor_role', 'directeur'
        ),
        now() - INTERVAL '2 days 5 hours'
    ),
    (
        '50000000-0000-0000-0000-000000000006',
        '88888888-8888-8888-8888-888888888888',
        'yassine.trabelsi@dsi31.edu',
        'ROLL_CALL_VALIDATED',
        'seances',
        '20000000-0000-0000-0000-000000000003',
        jsonb_build_object(
            'description', 'Validated the roll call for Web Development & Frameworks. 3 present, 1 late.',
            'category', 'attendance',
            'actor_role', 'enseignant'
        ),
        now() - INTERVAL '1 day 7 hours'
    ),
    (
        '50000000-0000-0000-0000-000000000007',
        '99999999-9999-9999-9999-999999999999',
        'director@dsi31.edu',
        'DIRECTOR_DECISION',
        'reclamations',
        '40000000-0000-0000-0000-000000000003',
        jsonb_build_object(
            'description', 'Rejected Ahmed Mansour''s claim for Professional English: no evidence and the 48-hour window had expired.',
            'category', 'claims',
            'actor_role', 'directeur'
        ),
        now() - INTERVAL '2 days'
    )
ON CONFLICT (id) DO NOTHING;
