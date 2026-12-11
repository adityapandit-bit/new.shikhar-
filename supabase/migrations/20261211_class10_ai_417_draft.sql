-- Class X AI (417), draft structure for CBSE 2026–27.
-- Source: https://cbseacademic.nic.in/web_material/Curriculum27/Sec/417-AI-X.pdf
-- Original draft notes. No chapter/topic is published or marked complete.
BEGIN;
DO $$
DECLARE v_class uuid; v_subject uuid; v_chapter uuid;
BEGIN
  SELECT id INTO STRICT v_class FROM public.learning_classes WHERE name='Class 10';
  INSERT INTO public.learning_subjects(class_id,name,description,is_active)
  VALUES(v_class,'Artificial Intelligence (417)','CBSE Class 10 AI: 2026–27; content in preparation',false)
  ON CONFLICT(class_id,name) DO NOTHING;
  SELECT id INTO STRICT v_subject FROM public.learning_subjects WHERE class_id=v_class AND name='Artificial Intelligence (417)';
  INSERT INTO public.learning_chapters(subject_id,title,chapter_number,is_published)
  SELECT v_subject,title,ord::integer,false FROM unnest(ARRAY[
    'Part A: Communication Skills-II',
    'Part A: Self-Management Skills-II',
    'Part A: Information and Communication Technology Skills-II',
    'Part A: Entrepreneurial Skills-II',
    'Part A: Green Skills-II',
    'Part B: Revisiting AI Project Cycle and Ethical Frameworks for AI',
    'Part B: Advanced Concepts of Modeling in AI',
    'Part B: Evaluating Models',
    'Part B: Statistical Data',
    'Part B: Computer Vision',
    'Part B: Natural Language Processing',
    'Part B: Advance Python'
  ]) WITH ORDINALITY AS units(title,ord)
  ON CONFLICT(subject_id,title) DO NOTHING;
  SELECT id INTO STRICT v_chapter FROM public.learning_chapters WHERE subject_id=v_subject AND title='Part A: Communication Skills-II';
  INSERT INTO public.learning_topics(chapter_id,title,content,topic_order,is_published)
  VALUES
    (v_chapter,'Communication process',E'Communication is the exchange of information and meaning. A sender forms an idea, encodes it as a message, and chooses a channel. The receiver decodes the message and can respond with feedback. Context and noise affect every stage.\n\nExample: a student emails a teacher to request a meeting. The email is the message and email is the channel; the teacher’s reply is feedback. If the request is vague, asking for clarification can complete the feedback loop.\n\nCheck: What is feedback? A response that helps the sender know how the message was received.',1,false),
    (v_chapter,'Methods and barriers',E'Verbal communication uses spoken words; non-verbal communication includes posture, facial expressions and gestures. Written communication includes letters and messages; visual communication includes charts and signs. Choose a method appropriate to the audience, purpose and urgency.\n\nBarriers include noise, unclear language, different assumptions, strong emotions and technical problems. Reduce them with simple words, active listening, appropriate channels and checking understanding.\n\nExample: when background noise makes a phone call difficult, move to a quieter place or send a clear written follow-up.',2,false),
    (v_chapter,'Effective communication and writing',E'For effective communication, be clear, concise, correct and respectful. Listen without interrupting, ask relevant questions and adapt examples to the audience. Avoid sharing someone’s personal details without permission.\n\nFor a formal email, use a meaningful subject, suitable greeting, brief paragraphs, a clear request, polite closing and your name. Proofread spelling, tone and recipient before sending.\n\nPractice: Write an email asking a teacher for clarification about an assignment. Include the assignment name, your specific question and a polite closing.',3,false)
  ON CONFLICT(chapter_id,title) DO NOTHING;
END $$;
COMMIT;
