-- Class 6 draft chapter hierarchy, based on NCERT 2026-27 textbook contents.
-- Draft only: no chapter is published until its original study content is reviewed.
-- Mathematics: https://ncert.nic.in/textbook/pdf/fegp1ps.pdf
-- Science: https://ncert.nic.in/textbook/pdf/fecu1ps.pdf
BEGIN;
DO $$
DECLARE v_class uuid; v_math uuid; v_science uuid;
BEGIN
  SELECT id INTO STRICT v_class FROM public.learning_classes WHERE name = 'Class 6';
  INSERT INTO public.learning_subjects(class_id,name,description,is_active)
    VALUES (v_class,'Mathematics','NCERT Grade 6 Mathematics',true),
           (v_class,'Science','NCERT Grade 6 Science',true)
    ON CONFLICT (class_id,name) DO NOTHING;
  SELECT id INTO STRICT v_math FROM public.learning_subjects WHERE class_id=v_class AND name='Mathematics';
  SELECT id INTO STRICT v_science FROM public.learning_subjects WHERE class_id=v_class AND name='Science';
  INSERT INTO public.learning_chapters(subject_id,title,chapter_number,is_published)
  SELECT v_math, title, ord::integer, false FROM unnest(ARRAY[
    'Patterns in Mathematics','Lines and Angles','Number Play','Data Handling and Presentation',
    'Prime Time','Perimeter and Area','Fractions','Playing with Constructions','Symmetry','The Other Side of Zero'
  ]) WITH ORDINALITY AS chapters(title,ord)
  ON CONFLICT (subject_id,title) DO NOTHING;
  INSERT INTO public.learning_chapters(subject_id,title,chapter_number,is_published)
  SELECT v_science, title, ord::integer, false FROM unnest(ARRAY[
    'The Wonderful World of Science','Diversity in the Living World','Mindful Eating: A Path to a Healthy Body',
    'Exploring Magnets','Measurement of Length and Motion','Materials Around Us','Temperature and its Measurement',
    'A Journey through States of Water','Methods of Separation in Everyday Life',
    'Living Creatures: Exploring their Characteristics','Nature’s Treasures','Beyond Earth'
  ]) WITH ORDINALITY AS chapters(title,ord)
  ON CONFLICT (subject_id,title) DO NOTHING;
END $$;
COMMIT;
