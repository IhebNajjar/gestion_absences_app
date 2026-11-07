-- ==============================================================================
-- SCHÉMA DE BASE DE DONNÉES : GESTION DES ABSENCES SCOLAIRES (DSI 31)
-- Plateforme Centralisée : Étudiants, Enseignants, Directeur
-- ==============================================================================

-- 1. EXTENSIONS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 2. TABLE CLASSES
CREATE TABLE IF NOT EXISTS public.classes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT UNIQUE NOT NULL,
    label TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- 3. TABLE MATIÈRES
CREATE TABLE IF NOT EXISTS public.matieres (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT UNIQUE NOT NULL,
    label TEXT NOT NULL,
    coefficient INT DEFAULT 1 NOT NULL,
    max_absences_allowed INT DEFAULT 3 NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- 4. TABLE PROFILES (Étudiants, Enseignants, Directeur)
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('etudiant', 'enseignant', 'directeur')),
    class_id UUID REFERENCES public.classes(id) ON DELETE SET NULL,
    avatar_url TEXT,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- 5. TABLE SÉANCES (Emploi du temps interactif)
CREATE TABLE IF NOT EXISTS public.seances (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    matiere_id UUID NOT NULL REFERENCES public.matieres(id) ON DELETE CASCADE,
    enseignant_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    class_id UUID NOT NULL REFERENCES public.classes(id) ON DELETE CASCADE,
    date_seance DATE NOT NULL,
    heure_debut TIME NOT NULL,
    heure_fin TIME NOT NULL,
    salle TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'planifiee' CHECK (status IN ('planifiee', 'en_cours', 'terminee', 'annulee')),
    auto_declaration_ouverte BOOLEAN DEFAULT false NOT NULL,
    code_pin TEXT,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- 6. TABLE PRÉSENCES (Fiches d'assiduité)
CREATE TABLE IF NOT EXISTS public.presences (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    seance_id UUID NOT NULL REFERENCES public.seances(id) ON DELETE CASCADE,
    etudiant_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    status TEXT NOT NULL DEFAULT 'absent' CHECK (status IN ('present', 'absent', 'retard', 'justifie')),
    declaration_type TEXT NOT NULL DEFAULT 'enseignant' CHECK (declaration_type IN ('auto_declare', 'enseignant', 'admin')),
    declared_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    validated_at TIMESTAMPTZ,
    validated_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    UNIQUE(seance_id, etudiant_id)
);

-- 7. TABLE RÉCLAMATIONS (Contestations et Justificatifs)
CREATE TABLE IF NOT EXISTS public.reclamations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    presence_id UUID NOT NULL REFERENCES public.presences(id) ON DELETE CASCADE,
    etudiant_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    motif TEXT NOT NULL,
    piece_jointe_url TEXT,
    status TEXT NOT NULL DEFAULT 'en_attente' CHECK (status IN ('en_attente', 'avis_enseignant', 'validee', 'rejetee')),
    avis_enseignant TEXT,
    decision_directeur TEXT,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    resolved_at TIMESTAMPTZ
);

-- 8. TABLE AUDIT LOGS (Traçabilité complète)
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

-- ==============================================================================
-- 9. SÉCURITÉ & ROW LEVEL SECURITY (RLS)
-- ==============================================================================
ALTER TABLE public.classes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.matieres ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seances ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.presences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reclamations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

-- Politiques RLS permissives pour environnement académique et démonstration
CREATE POLICY "Public classes access" ON public.classes FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public matieres access" ON public.matieres FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public profiles access" ON public.profiles FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public seances access" ON public.seances FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public presences access" ON public.presences FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public reclamations access" ON public.reclamations FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public audit_logs access" ON public.audit_logs FOR ALL USING (true) WITH CHECK (true);

-- ==============================================================================
-- 10. JEU DE DONNÉES DE DÉMONSTRATION (SEEDS)
-- ==============================================================================

-- Classes
INSERT INTO public.classes (id, code, label)
VALUES 
    ('11111111-1111-1111-1111-111111111111', 'DSI31', 'DSI 3.1 Informatique'),
    ('22222222-2222-2222-2222-222222222222', 'DSI32', 'DSI 3.2 Informatique')
ON CONFLICT (id) DO NOTHING;

-- Matières
INSERT INTO public.matieres (id, code, label, coefficient, max_absences_allowed)
VALUES 
    ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'MOB-CROSS', 'Développement Cross-Platform (Flutter)', 3, 3),
    ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'DEV-WEB', 'Développement Web & Frameworks', 3, 3),
    ('cccccccc-cccc-cccc-cccc-cccccccccccc', 'CLOUD-OPS', 'Cloud Computing & DevOps', 2, 2),
    ('dddddddd-dddd-dddd-dddd-dddddddddddd', 'ANG-PRO', 'Anglais Professionnel', 1, 2)
ON CONFLICT (id) DO NOTHING;

-- Profils de test (Étudiants, Enseignant, Directeur)
INSERT INTO public.profiles (id, email, full_name, role, class_id)
VALUES
    -- Directeur
    ('99999999-9999-9999-9999-999999999999', 'directeur@dsi31.tn', 'Dr. Moncef Ben Salem', 'directeur', NULL),
    -- Enseignant
    ('88888888-8888-8888-8888-888888888888', 'prof@dsi31.tn', 'Pr. Yassine Trabelsi', 'enseignant', NULL),
    -- Étudiants (Classe DSI 31)
    ('77777777-7777-7777-7777-777777777771', 'iheb.najjar@dsi31.tn', 'Iheb Najjar', 'etudiant', '11111111-1111-1111-1111-111111111111'),
    ('77777777-7777-7777-7777-777777777772', 'sarah.khalil@dsi31.tn', 'Sarah Khalil', 'etudiant', '11111111-1111-1111-1111-111111111111'),
    ('77777777-7777-7777-7777-777777777773', 'ahmed.mansour@dsi31.tn', 'Ahmed Mansour', 'etudiant', '11111111-1111-1111-1111-111111111111'),
    ('77777777-7777-7777-7777-777777777774', 'mariem.ayadi@dsi31.tn', 'Mariem Ayadi', 'etudiant', '11111111-1111-1111-1111-111111111111')
ON CONFLICT (id) DO NOTHING;

-- Séances de la semaine (Exemples)
INSERT INTO public.seances (id, matiere_id, enseignant_id, class_id, date_seance, heure_debut, heure_fin, salle, status, auto_declaration_ouverte, code_pin)
VALUES
    ('s0000001-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE, '08:30:00', '10:00:00', 'Lab Info 3', 'en_cours', true, '1234'),
    ('s0000002-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE, '10:15:00', '11:45:00', 'Lab Info 3', 'planifiee', false, NULL),
    ('s0000003-0000-0000-0000-000000000003', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE + INTERVAL '1 day', '08:30:00', '10:00:00', 'Amphi B', 'planifiee', false, NULL),
    ('s0000004-0000-0000-0000-000000000004', 'cccccccc-cccc-cccc-cccc-cccccccccccc', '88888888-8888-8888-8888-888888888888', '11111111-1111-1111-1111-111111111111', CURRENT_DATE + INTERVAL '2 day', '14:00:00', '15:30:00', 'Salle 204', 'planifiee', false, NULL)
ON CONFLICT (id) DO NOTHING;

-- Exemples de présences passées pour alimenter l'historique et les statistiques
INSERT INTO public.presences (id, seance_id, etudiant_id, status, declaration_type, declared_at, validated_at)
VALUES
    ('p0000001-0000-0000-0000-000000000001', 's0000001-0000-0000-0000-000000000001', '77777777-7777-7777-7777-777777777771', 'present', 'auto_declare', now(), now()),
    ('p0000002-0000-0000-0000-000000000002', 's0000001-0000-0000-0000-000000000001', '77777777-7777-7777-7777-777777777772', 'retard', 'enseignant', now(), now()),
    ('p0000003-0000-0000-0000-000000000001', 's0000001-0000-0000-0000-000000000001', '77777777-7777-7777-7777-777777777773', 'absent', 'enseignant', now(), now()),
    ('p0000004-0000-0000-0000-000000000001', 's0000001-0000-0000-0000-000000000001', '77777777-7777-7777-7777-777777777774', 'present', 'enseignant', now(), now())
ON CONFLICT (id) DO NOTHING;
