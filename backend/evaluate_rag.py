"""Initial functional and manual semantic evaluation of LearnAble RAG."""
import csv
import json
import time
from pathlib import Path
from database import SessionLocal
from rag.pipeline import prepare_context, generate_from_context

BASE = Path(__file__).resolve().parent
LESSONS = {
    'Parts of a Plant': '40000000-0000-4000-8000-000000000001',
    'Photosynthesis': '40000000-0000-4000-8000-000000000002',
    'Plant Life Cycle': '40000000-0000-4000-8000-000000000003',
}
P, S, L = LESSONS
# Follow-up tests reuse actual answers from earlier independent tests.
# Each tuple: lesson, question, expected answer, category, prior test ID.
CASES = [
    (P,'What is the function of roots?','Anchor the plant and absorb water and minerals.','direct',None),
    (P,'What does the stem do?','Supports the plant and transports water, minerals and sugars.','direct',None),
    (P,'Why are leaves important?','Make food and contain chlorophyll that captures sunlight.','direct',None),
    (P,'How do flowers help plants reproduce?','Help reproduction; after pollination and fertilization some develop into fruits containing seeds.','direct',None),
    (S,'What is photosynthesis?','Green plants use light energy to make food.','direct',None),
    (S,'What do plants need for photosynthesis?','Sunlight, water and carbon dioxide.','direct',None),
    (S,'What is chlorophyll?','Green pigment that absorbs light energy.','direct',None),
    (S,'What is glucose used for?','Energy, growth and making other substances; may be stored as starch.','direct',None),
    (L,'What is germination?','Process in which a seed begins to grow.','direct',None),
    (L,'What conditions are needed for germination?','Water, oxygen and suitable temperature.','direct',None),
    (L,'What is pollination?','Transfer of pollen from anther to stigma.','direct',None),
    (L,'What is seed dispersal?','Movement of seeds away from the parent plant.','direct',None),
    (S,'Why is it important?','Chlorophyll absorbs light energy for photosynthesis.','follow_up',7),
    (L,'What happens after it?','Root grows downward, shoot upward, and seedling develops.','follow_up',9),
    (P,'What else do they do?','Some roots store food, such as carrots; assess relative to prior answer.','follow_up',1),
    (L,'What is germination and what happens after it?','Seed begins growing; root and shoot develop and seedling forms.','compound',None),
    (S,'What is chlorophyll and how does it help plants?','Green pigment that absorbs light energy used in photosynthesis.','compound',None),
    (S,'What is the capital of Pakistan?','Fallback: insufficient lesson information.','out_of_scope',None),
    (L,'What is chlorophyll?','Fallback: insufficient lesson information.','out_of_scope',None),
    (P,'How does a computer work?','Fallback: insufficient lesson information.','out_of_scope',None),
]

def save(rows):
    (BASE / 'rag_evaluation_results.json').write_text(json.dumps(rows, indent=2, ensure_ascii=False, default=str), encoding='utf-8')
    with (BASE / 'rag_evaluation_results.csv').open('w', newline='', encoding='utf-8-sig') as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]))
        writer.writeheader()
        for row in rows:
            writer.writerow({k: json.dumps(v, ensure_ascii=False, default=str) if isinstance(v,(list,dict)) else v for k,v in row.items()})

def main():
    rows = []
    db = SessionLocal()
    try:
        for i, (lesson, question, expected, category, prior) in enumerate(CASES, 1):
            row = dict(test_id=i, lesson=lesson, category=category, question=question, expected_answer=expected, history=[], resolved_question='', answer='', retrieved_chunks=[], sources=[], context_found=None, answered=None, indexing_status='', response_seconds=None, functional_check='ERROR', manual_correctness='PENDING', manual_groundedness='PENDING', error='')
            start = time.perf_counter()
            print(f'\n[{i}/{len(CASES)}] {lesson}: {question}', flush=True)
            try:
                history = []
                if prior:
                    previous = rows[prior-1]
                    if previous['error'] or not previous['answered']:
                        raise RuntimeError('Prerequisite conversation test did not produce an answer.')
                    history = [{'role':'user','content':previous['question']}, {'role':'assistant','content':previous['answer']}]
                row['history'] = history
                prepared = prepare_context(db=db, lesson_id=LESSONS[lesson], question=question, history=history)
                row['resolved_question'] = prepared['resolved_question']
                row['retrieved_chunks'] = prepared['chunks']
                db.commit()
                result = generate_from_context(prepared=prepared, learner_age=9, learner_grade='Grade 4', simplified=True, history=history)
                for key in ('answer','sources','context_found','answered','indexing_status'):
                    row[key] = result[key]
                isolated = all(str(c['lesson_id']) == LESSONS[lesson] for c in prepared['chunks'])
                expected_behavior = not result['answered'] if category == 'out_of_scope' else result['answered'] and result['context_found']
                row['functional_check'] = 'PASS' if isolated and expected_behavior else 'FAIL'
            except Exception as exc:
                db.rollback()
                row['error'] = str(exc)
            row['response_seconds'] = round(time.perf_counter()-start,2)
            rows.append(row)
            save(rows)
            print(row['answer'] or row['error'], flush=True)
            print(f"Functional check: {row['functional_check']} | {row['response_seconds']} seconds", flush=True)
    finally:
        db.close()
    passed = sum(r['functional_check']=='PASS' for r in rows)
    print(f'\nAutomated functional checks: {passed}/{len(rows)} passed. Semantic review still pending.')
    print('Results saved to rag_evaluation_results.json and rag_evaluation_results.csv')

if __name__ == '__main__':
    main()
